import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../features/warranties/data/sqlite_warranty_repository.dart';
import '../features/warranties/data/vault_cipher.dart';
import '../features/warranties/domain/warranty.dart';
import '../features/warranties/domain/warranty_repository.dart';
import 'settings.dart';

typedef PickReceipt = Future<Uint8List?> Function();

Future<GetIt> bootstrap() async {
  final root = await getApplicationSupportDirectory();
  final receipts = Directory(path.join(root.path, 'receipts'));
  await receipts.create(recursive: true);
  final settings = await AppSettings.load();
  final database = await SqliteWarrantyRepository.open(
    databaseFactory,
    path.join(root.path, 'warranty_vault.db'),
  );
  try {
    const storage = FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.unlocked_this_device,
      ),
    );
    final key = await database.transaction((txn) async {
      const keyName = 'warranty_vault_aes256_v1';
      final existing = await storage.read(key: keyName);
      if (existing != null) return SecretKey(base64Decode(existing));
      final records = await txn.query(
        SqliteWarrantyRepository.table,
        columns: ['id'],
        limit: 1,
      );
      if (records.isNotEmpty) throw const VaultException(VaultIssue.storage);
      final key = await AesGcm.with256bits().newSecretKey();
      await storage.write(
        key: keyName,
        value: base64Encode(await key.extractBytes()),
      );
      return key;
    }, exclusive: true);
    final repository = SqliteWarrantyRepository(
      database,
      receipts,
      VaultCipher(key),
    );
    await repository.recoverOrphans();
    final picker = ImagePicker();
    final services = GetIt.asNewInstance()
      ..registerSingleton<WarrantyRepository>(repository)
      ..registerSingleton<AppSettings>(settings)
      ..registerSingleton<PickReceipt>(() async {
        final result = await picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        );
        if (result == null) return null;
        try {
          if (await result.length() > WarrantyInput.maxReceiptBytes) {
            throw const VaultException(VaultIssue.invalidReceipt);
          }
          return await result.readAsBytes();
        } finally {
          await _discardPickerCopy(result.path);
        }
      });
    return services;
  } catch (_) {
    await database.close();
    settings.dispose();
    rethrow;
  }
}

Future<void> _discardPickerCopy(String selectedPath) async {
  try {
    final cache = await (await getTemporaryDirectory()).resolveSymbolicLinks();
    final file = File(await File(selectedPath).resolveSymbolicLinks());
    if (path.isWithin(cache, file.path)) await file.delete();
  } on Exception {
    // Cleanup of the image picker's private cache is best effort.
  }
}
