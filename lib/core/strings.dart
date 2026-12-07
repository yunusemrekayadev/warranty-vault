import 'package:flutter/widgets.dart';

import '../features/warranties/domain/warranty.dart';
import '../features/warranties/domain/warranty_repository.dart';
import '../l10n/app_localizations.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get strings => AppLocalizations.of(this)!;
}

String issueText(AppLocalizations strings, VaultIssue issue) => switch (issue) {
  VaultIssue.invalidInput => strings.invalidInput,
  VaultIssue.invalidReceipt => strings.invalidReceipt,
  VaultIssue.missingRecord => strings.missing,
  VaultIssue.storage => strings.storageError,
};

String statusText(AppLocalizations strings, WarrantyStatus status) =>
    switch (status) {
      WarrantyStatus.active => strings.active,
      WarrantyStatus.expiring => strings.expiring,
      WarrantyStatus.expired => strings.expired,
    };
