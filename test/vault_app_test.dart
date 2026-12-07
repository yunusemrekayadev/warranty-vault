import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/features/warranties/domain/warranty.dart';
import 'package:warranty_vault/features/warranties/domain/warranty_repository.dart';
import 'package:warranty_vault/vault_app.dart';

import 'support/fixtures.dart';

void main() {
  testWidgets('filters, searches, and opens a warranty on a narrow screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeRepository([
      Warranty(
        id: '1',
        product: 'Camera Lens',
        store: 'Optics Shop',
        expiresOn: calendarDay(DateTime.now()),
        hasReceipt: true,
      ),
      Warranty(
        id: '2',
        product: 'Power Drill',
        store: 'Workshop',
        expiresOn: DateTime.utc(2020),
        hasReceipt: false,
      ),
    ]);
    await tester.pumpWidget(VaultApp(services: testServices(repository)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expired · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Camera Lens'), findsNothing);
    expect(find.text('Jan 1, 2020'), findsOneWidget);
    await tester.tap(find.text('All · 2'));
    await tester.enterText(find.byType(TextField), 'optics');
    await tester.pumpAndSettle();
    expect(find.text('Power Drill'), findsNothing);
    await tester.ensureVisible(find.text('Camera Lens'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera Lens'));
    await tester.pumpAndSettle();
    expect(find.text('Warranty details'), findsOneWidget);
    expect(find.text('View receipt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows validation and switches the interface to Turkish', (
    tester,
  ) async {
    await tester.pumpWidget(
      VaultApp(services: testServices(FakeRepository([]))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add warranty'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save warranty'));
    await tester.tap(find.text('Save warranty'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a product name'), findsOneWidget);
    expect(find.text('Select the warranty end date.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turkish').last);
    await tester.pumpAndSettle();
    expect(find.text('Ayarlar'), findsOneWidget);
  });

  testWidgets('recovers when the list read fails', (tester) async {
    final repo = FakeRepository([])..issue = VaultIssue.storage;
    await tester.pumpWidget(VaultApp(services: testServices(repo)));
    await tester.pumpAndSettle();
    expect(
      find.text('The vault could not complete the operation.'),
      findsOneWidget,
    );
    repo.issue = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No warranties yet'), findsOneWidget);
  });
}
