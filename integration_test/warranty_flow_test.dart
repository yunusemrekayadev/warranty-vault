import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:warranty_vault/features/warranties/data/sqlite_warranty_repository.dart';
import 'package:warranty_vault/features/warranties/data/vault_cipher.dart';
import 'package:warranty_vault/main.dart' as app;
import 'package:warranty_vault/vault_app.dart';

import '../test/support/fixtures.dart';

Future<void> tap(WidgetTester tester, String text, {bool last = false}) async {
  final found = find.text(text);
  final target = last ? found.last : found;
  await tester.ensureVisible(target);
  await waitFor(tester, target.hitTestable());
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> revealOnDashboard(WidgetTester tester, String text) async {
  await waitFor(tester, find.text('Warranty Vault'));
  await tester.scrollUntilVisible(
    find.text(text),
    160,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> waitFor(WidgetTester tester, Finder target) async {
  final timeout = Stopwatch()..start();
  while (target.evaluate().isEmpty &&
      timeout.elapsed < const Duration(seconds: 10)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(target, findsOneWidget);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('starts the installed app with platform secure storage', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
  });

  testWidgets('adds, views, edits, and deletes a warranty with a receipt', (
    tester,
  ) async {
    final folder = await Directory.systemTemp.createTemp('warranty-flow-');
    final database = await SqliteWarrantyRepository.open(
      databaseFactory,
      path.join(folder.path, 'vault.db'),
    );
    addTearDown(() async {
      await database.close();
      await folder.delete(recursive: true);
    });
    final receipts = await Directory(path.join(folder.path, 'receipts'))
        .create();
    final repository = SqliteWarrantyRepository(
      database,
      receipts,
      VaultCipher(await AesGcm.with256bits().newSecretKey()),
    );
    await tester.pumpWidget(VaultApp(services: testServices(repository)));
    await tester.pumpAndSettle();
    await tap(tester, 'Add warranty');
    await tester.enterText(find.byType(TextFormField).at(0), 'Film Camera');
    await tester.enterText(find.byType(TextFormField).at(1), 'North Photo');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'Select date');
    await tap(tester, 'OK');
    await tap(tester, 'Attach receipt');
    expect(find.text('Replace receipt'), findsOneWidget);
    await tap(tester, 'Save warranty');
    await revealOnDashboard(tester, 'Film Camera');
    await tap(tester, 'Film Camera');
    await tap(tester, 'View receipt');
    await waitFor(
      tester,
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.semanticLabel == 'Receipt image',
      ),
    );
    await tap(tester, 'Close');
    await tap(tester, 'Edit');
    await tester.enterText(find.byType(TextFormField).at(0), 'Film Camera Kit');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'Save warranty');
    expect(find.text('Film Camera Kit'), findsOneWidget);
    await tap(tester, 'Delete warranty');
    await tap(tester, 'Delete warranty', last: true);
    await revealOnDashboard(tester, 'No warranties yet');
    expect(find.text('No warranties yet'), findsOneWidget);
    expect(await receipts.list().isEmpty, isTrue);
  });
}
