import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:warranty_vault/features/warranties/data/sqlite_warranty_repository.dart';
import 'package:warranty_vault/features/warranties/data/vault_cipher.dart';
import 'package:warranty_vault/features/warranties/domain/warranty.dart';
import 'package:warranty_vault/features/warranties/domain/warranty_repository.dart';

import 'support/fixtures.dart';

void main() {
  late Directory directory;
  late Directory receipts;
  late Database database;
  late VaultCipher cipher;
  late SqliteWarrantyRepository repo;
  late String dbPath;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vault-test-');
    receipts = await Directory(path.join(directory.path, 'receipts')).create();
    dbPath = path.join(directory.path, 'vault.db');
    database = await SqliteWarrantyRepository.open(databaseFactoryFfi, dbPath);
    cipher = VaultCipher(await AesGcm.with256bits().newSecretKey());
    repo = SqliteWarrantyRepository(database, receipts, cipher);
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  WarrantyInput input(
    String name,
    int day, {
    ReceiptChange receipt = const KeepReceipt(),
  }) => WarrantyInput(
    product: name,
    store: 'Test Store',
    expiresOn: DateTime(2027, 3, day),
    receipt: receipt,
  );

  test(
    'encrypts payload and receipt, sorts by date, and survives reopening',
    () async {
      final receipt = sampleReceipt();
      final later = (await repo.save(
        input('Private Camera', 25, receipt: ReplaceReceipt(receipt)),
      ) as Success<Warranty>).value;
      await repo.save(input('Earlier', 1));
      final rows = await database.query(SqliteWarrantyRepository.table);
      expect(
        latin1.decode(rows.first['payload']! as Uint8List),
        isNot(contains('Private Camera')),
      );
      final encryptedFile = (await receipts.list().single) as File;
      expect(await encryptedFile.readAsBytes(), isNot(orderedEquals(receipt)));
      await database.close();
      database = await SqliteWarrantyRepository.open(
        databaseFactoryFfi,
        dbPath,
      );
      repo = SqliteWarrantyRepository(database, receipts, cipher);
      final read = (await repo.list() as Success<List<Warranty>>).value;
      expect(read.map((record) => record.product), [
        'Earlier',
        'Private Camera',
      ]);
      expect(
        (await repo.readReceipt(later.id) as Success<Uint8List>).value,
        receipt,
      );
    },
  );

  test('keeps, replaces, removes, and cleans up receipt files', () async {
    final png = sampleReceipt();
    final id = (await repo.save(
      input('Camera', 2, receipt: ReplaceReceipt(png)),
    ) as Success<Warranty>).value.id;
    final firstFile = (await receipts.list().single) as File;
    expect(
      await repo.save(input('Camera Plus', 3), id: id),
      isA<Success<Warranty>>(),
    );
    expect(await firstFile.exists(), isTrue);
    await repo.save(
      input('Camera Plus', 3, receipt: ReplaceReceipt(png)),
      id: id,
    );
    expect(await firstFile.exists(), isFalse);
    final orphan = await File(path.join(receipts.path, 'orphan.vault'))
        .writeAsString('orphan');
    await repo.recoverOrphans();
    expect(await orphan.exists(), isFalse);
    expect(await receipts.list().length, 1);
    final changed = (await repo.save(
      input('Camera Plus', 3, receipt: const RemoveReceipt()),
      id: id,
    ) as Success<Warranty>).value;
    expect(changed.hasReceipt, isFalse);
    expect(await receipts.list().isEmpty, isTrue);
    expect(await repo.delete(id), isA<Success<void>>());
    expect((await repo.list() as Success<List<Warranty>>).value, isEmpty);
  });

  test(
    'returns typed failures for invalid input, missing records, and tampering',
    () async {
      expect(
        (await repo.save(input(' ', 1)) as Failure<Warranty>).issue,
        VaultIssue.invalidInput,
      );
      expect(
        (await repo.save(
          input('Camera', 2, receipt: ReplaceReceipt(Uint8List(16))),
        ) as Failure<Warranty>).issue,
        VaultIssue.invalidReceipt,
      );
      expect(
        (await repo.save(
          input('Camera', 2),
          id: 'missing',
        ) as Failure<Warranty>).issue,
        VaultIssue.missingRecord,
      );
      expect(
        (await repo.readReceipt('missing') as Failure<Uint8List>).issue,
        VaultIssue.missingRecord,
      );
      expect(
        (await repo.delete('missing') as Failure<void>).issue,
        VaultIssue.missingRecord,
      );

      final saved = (await repo.save(
        input('Camera', 2, receipt: ReplaceReceipt(sampleReceipt())),
      ) as Success<Warranty>).value;
      final file = (await receipts.list().single) as File;
      final encrypted = await file.readAsBytes();
      encrypted[encrypted.length - 1] ^= 1;
      await file.writeAsBytes(encrypted);
      expect(
        (await repo.readReceipt(saved.id) as Failure<Uint8List>).issue,
        VaultIssue.storage,
      );

      await database.update(
        SqliteWarrantyRepository.table,
        {'expires_on': 0},
        where: 'id = ?',
        whereArgs: [saved.id],
      );
      expect(
        (await repo.list() as Failure<List<Warranty>>).issue,
        VaultIssue.storage,
      );
    },
  );
}
