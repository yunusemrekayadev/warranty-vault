import 'dart:typed_data';

enum WarrantyStatus { active, expiring, expired }

DateTime calendarDay(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

class Warranty {
  const Warranty({
    required this.id,
    required this.product,
    required this.store,
    required this.expiresOn,
    required this.hasReceipt,
  });

  final String id;
  final String product;
  final String store;
  final DateTime expiresOn;
  final bool hasReceipt;

  WarrantyStatus statusOn(DateTime today) {
    final remaining = expiresOn.difference(calendarDay(today)).inDays;
    if (remaining < 0) return WarrantyStatus.expired;
    if (remaining <= 30) return WarrantyStatus.expiring;
    return WarrantyStatus.active;
  }
}

sealed class ReceiptChange {
  const ReceiptChange();
}

final class KeepReceipt extends ReceiptChange {
  const KeepReceipt();
}

final class RemoveReceipt extends ReceiptChange {
  const RemoveReceipt();
}

final class ReplaceReceipt extends ReceiptChange {
  const ReplaceReceipt(this.bytes);
  final Uint8List bytes;
}

class WarrantyInput {
  const WarrantyInput({
    required this.product,
    required this.store,
    required this.expiresOn,
    this.receipt = const KeepReceipt(),
  });

  static const maxTextLength = 100;
  static const maxReceiptBytes = 8 * 1024 * 1024;

  final String product;
  final String store;
  final DateTime expiresOn;
  final ReceiptChange receipt;

  static bool validProduct(String value) =>
      value.trim().isNotEmpty && value.trim().length <= maxTextLength;

  static bool validReceipt(Uint8List bytes) {
    if (bytes.length < 12 || bytes.length > maxReceiptBytes) return false;
    final jpeg = bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff;
    final png = const [
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ].asMap().entries.every((entry) => bytes[entry.key] == entry.value);
    final webp =
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP';
    return jpeg || png || webp;
  }
}
