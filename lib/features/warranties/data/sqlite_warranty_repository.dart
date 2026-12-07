import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../domain/warranty.dart';
import '../domain/warranty_repository.dart';
import 'vault_cipher.dart';

class SqliteWarrantyRepository implements WarrantyRepository {
  SqliteWarrantyRepository(this.database, this.receipts, this.cipher);

  static const table = 'warranties';
  final Database database;
  final Directory receipts;
  final VaultCipher cipher;
  final _uuid = const Uuid();

  static Future<Database> open(DatabaseFactory factory, String dbPath) =>
      factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE warranties (
                id TEXT PRIMARY KEY NOT NULL,
                expires_on INTEGER NOT NULL,
                payload BLOB NOT NULL,
                receipt_id TEXT UNIQUE
              )
            ''');
            await db.execute('''
              CREATE INDEX warranties_expiry ON warranties(expires_on, id)
            ''');
          },
        ),
      );

  @override
  Future<VaultResult<List<Warranty>>> list() => _guard(() async {
    final rows = await database.query(table, orderBy: 'expires_on, id');
    return Future.wait(rows.map(_decode));
  });

  @override
  Future<VaultResult<Warranty>> save(WarrantyInput input, {String? id}) =>
      _guard(() async {
        final store = input.store.trim();
        if (!WarrantyInput.validProduct(input.product) ||
            store.length > WarrantyInput.maxTextLength) {
          throw const VaultException(VaultIssue.invalidInput);
        }
        final change = input.receipt;
        if (change is ReplaceReceipt &&
            !WarrantyInput.validReceipt(change.bytes)) {
          throw const VaultException(VaultIssue.invalidReceipt);
        }
        final recordId = id ?? _uuid.v4();
        final expires = calendarDay(input.expiresOn);
        File? newFile;
        String? oldReceipt;
        late Warranty saved;
        try {
          saved = await database.transaction((txn) async {
            final old = id == null ? null : await _row(txn, id);
            oldReceipt = old?['receipt_id'] as String?;
            final receiptId = switch (change) {
              KeepReceipt() => oldReceipt,
              RemoveReceipt() => null,
              ReplaceReceipt() => _uuid.v4(),
            };
            if (change is ReplaceReceipt && receiptId != null) {
              final encoded = await cipher.seal(
                change.bytes,
                utf8.encode('receipt:$recordId:$receiptId'),
              );
              final file = _receiptFile(receiptId);
              newFile = file;
              await file.writeAsBytes(encoded, flush: true);
            }
            final payload = await cipher.seal(
              utf8.encode(
                jsonEncode({'product': input.product.trim(), 'store': store}),
              ),
              _recordContext(recordId, expires, receiptId),
            );
            final row = <String, Object?>{
              'id': recordId,
              'expires_on': expires.millisecondsSinceEpoch,
              'payload': payload,
              'receipt_id': receiptId,
            };
            if (id == null) {
              await txn.insert(table, row);
            } else {
              await txn.update(table, row, where: 'id = ?', whereArgs: [id]);
            }
            return Warranty(
              id: recordId,
              product: input.product.trim(),
              store: store,
              expiresOn: expires,
              hasReceipt: receiptId != null,
            );
          }, exclusive: true);
        } on Exception {
          if (newFile case final file?) await _discard(file);
          rethrow;
        }
        if (oldReceipt case final previous? when change is! KeepReceipt) {
          await _discard(_receiptFile(previous));
        }
        return saved;
      });

  @override
  Future<VaultResult<Uint8List>> readReceipt(String id) => _guard(() async {
    return database.transaction((txn) async {
      final row = await _row(txn, id);
      final receiptId = row['receipt_id'] as String?;
      if (receiptId == null) {
        throw const VaultException(VaultIssue.missingRecord);
      }
      return cipher.open(
        await _receiptFile(receiptId).readAsBytes(),
        utf8.encode('receipt:$id:$receiptId'),
      );
    });
  });

  @override
  Future<VaultResult<void>> delete(String id) => _guard(() async {
    final receiptId = await database.transaction((txn) async {
      final row = await _row(txn, id);
      await txn.delete(table, where: 'id = ?', whereArgs: [id]);
      return row['receipt_id'] as String?;
    });
    if (receiptId != null) await _discard(_receiptFile(receiptId));
  });

  Future<void> recoverOrphans() async {
    await database.transaction((txn) async {
      final rows = await txn.query(table, columns: ['receipt_id']);
      final referenced = rows
          .map((row) => row['receipt_id'])
          .whereType<String>()
          .toSet();
      await for (final entity in receipts.list(followLinks: false)) {
        if (entity is File &&
            path.extension(entity.path) == '.vault' &&
            !referenced.contains(path.basenameWithoutExtension(entity.path))) {
          await _discard(entity);
        }
      }
    }, exclusive: true);
  }

  Future<Warranty> _decode(Map<String, Object?> row) async {
    final id = row['id']! as String;
    final expires = DateTime.fromMillisecondsSinceEpoch(
      row['expires_on']! as int,
      isUtc: true,
    );
    final receiptId = row['receipt_id'] as String?;
    final data = jsonDecode(
      utf8.decode(
        await cipher.open(
          row['payload']! as Uint8List,
          _recordContext(id, expires, receiptId),
        ),
      ),
    ) as Map<String, dynamic>;
    return Warranty(
      id: id,
      product: data['product'] as String,
      store: data['store'] as String,
      expiresOn: expires,
      hasReceipt: receiptId != null,
    );
  }

  static List<int> _recordContext(String id, DateTime day, String? receiptId) =>
      utf8.encode(
        'record:$id:${day.millisecondsSinceEpoch}:${receiptId ?? ""}',
      );

  Future<Map<String, Object?>> _row(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw const VaultException(VaultIssue.missingRecord);
    return rows.single;
  }

  File _receiptFile(String id) {
    if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(id)) {
      throw const VaultException(VaultIssue.storage);
    }
    return File(path.join(receipts.path, '$id.vault'));
  }

  Future<void> _discard(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // A file left after a failed cleanup is reconciled on the next startup.
    }
  }

  Future<VaultResult<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on VaultException catch (error) {
      return Failure(error.issue);
    } on Exception {
      return const Failure(VaultIssue.storage);
    }
  }
}
