import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:warranty_vault/core/bootstrap.dart';
import 'package:warranty_vault/core/settings.dart';
import 'package:warranty_vault/features/warranties/domain/warranty.dart';
import 'package:warranty_vault/features/warranties/domain/warranty_repository.dart';

Uint8List sampleReceipt() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAFElEQVR4nGMUjg9mwAaYsIoOWgkAnyYA1du/HDkAAAAASUVORK5CYII=',
);

GetIt testServices(WarrantyRepository repository) => GetIt.asNewInstance()
  ..registerSingleton<WarrantyRepository>(repository)
  ..registerSingleton(AppSettings(locale: const Locale('en')))
  ..registerSingleton<PickReceipt>(() async => sampleReceipt());

class FakeRepository implements WarrantyRepository {
  FakeRepository(this.records);
  final List<Warranty> records;
  VaultIssue? issue;

  @override
  Future<VaultResult<List<Warranty>>> list() async =>
      issue == null ? Success(records) : Failure(issue!);

  @override
  Future<VaultResult<Warranty>> save(WarrantyInput input, {String? id}) async {
    final record = Warranty(
      id: id ?? 'new-record',
      product: input.product,
      store: input.store,
      expiresOn: input.expiresOn,
      hasReceipt: input.receipt is ReplaceReceipt,
    );
    records.removeWhere((old) => old.id == record.id);
    records.add(record);
    return Success(record);
  }

  @override
  Future<VaultResult<Uint8List>> readReceipt(String id) async =>
      Success(sampleReceipt());

  @override
  Future<VaultResult<void>> delete(String id) async {
    records.removeWhere((record) => record.id == id);
    return const Success(null);
  }
}
