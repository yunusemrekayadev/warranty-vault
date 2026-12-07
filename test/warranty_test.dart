import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/features/warranties/domain/warranty.dart';

import 'support/fixtures.dart';

void main() {
  test('status uses calendar days and includes the 30-day boundary', () {
    final today = DateTime(2027, 2, 1, 23, 59);
    WarrantyStatus status(int days) => Warranty(
      id: 'sample',
      product: 'Camera',
      store: '',
      expiresOn: calendarDay(today).add(Duration(days: days)),
      hasReceipt: false,
    ).statusOn(today);

    expect(status(-1), WarrantyStatus.expired);
    expect(status(0), WarrantyStatus.expiring);
    expect(status(30), WarrantyStatus.expiring);
    expect(status(31), WarrantyStatus.active);
  });

  test('validates product names and bounds receipt input', () {
    expect(WarrantyInput.validProduct('   '), isFalse);
    expect(WarrantyInput.validProduct('x' * 101), isFalse);
    expect(WarrantyInput.validProduct(' Camera '), isTrue);
    expect(WarrantyInput.validReceipt(Uint8List(32)), isFalse);
    expect(
      WarrantyInput.validReceipt(Uint8List(WarrantyInput.maxReceiptBytes + 1)),
      isFalse,
    );
    expect(WarrantyInput.validReceipt(sampleReceipt()), isTrue);
  });
}
