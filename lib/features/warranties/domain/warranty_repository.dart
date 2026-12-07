import 'dart:typed_data';

import 'warranty.dart';

enum VaultIssue { invalidInput, invalidReceipt, missingRecord, storage }

sealed class VaultResult<T> {
  const VaultResult();
}

final class Success<T> extends VaultResult<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends VaultResult<T> {
  const Failure(this.issue);
  final VaultIssue issue;
}

class VaultException implements Exception {
  const VaultException(this.issue);
  final VaultIssue issue;
}

abstract interface class WarrantyRepository {
  Future<VaultResult<List<Warranty>>> list();
  Future<VaultResult<Warranty>> save(WarrantyInput input, {String? id});
  Future<VaultResult<Uint8List>> readReceipt(String id);
  Future<VaultResult<void>> delete(String id);
}
