# Warranty Vault

[![Flutter CI](https://github.com/yunusemrekayadev/warranty-vault/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/yunusemrekayadev/warranty-vault/actions/workflows/ci.yml)

Keep warranty dates and receipts together on your device. Warranty Vault is project 01 in the Flutter portfolio.

## Screenshots

Light theme, English:

| Dashboard | Warranty details | Add a warranty | Settings |
| --- | --- | --- | --- |
| <img src="docs/screenshots/dashboard.png" alt="Dashboard with status counters, search, filters, and warranty cards" width="200"> | <img src="docs/screenshots/details.png" alt="Warranty details with status, end date, time left, and receipt" width="200"> | <img src="docs/screenshots/add-warranty.png" alt="Warranty form with product, store, end date, and a receipt preview" width="200"> | <img src="docs/screenshots/settings.png" alt="Settings with theme picker, language list, and privacy note" width="200"> |

Dark theme, Turkish:

| Ana sayfa | Garanti ayrıntıları | Garanti ekle | Ayarlar |
| --- | --- | --- | --- |
| <img src="docs/screenshots/dashboard-dark.png" alt="Dashboard in Turkish with the dark theme" width="200"> | <img src="docs/screenshots/details-dark.png" alt="Warranty details in Turkish with the dark theme" width="200"> | <img src="docs/screenshots/add-warranty-dark.png" alt="Warranty form in Turkish with the dark theme" width="200"> | <img src="docs/screenshots/settings-dark.png" alt="Settings in Turkish with the dark theme" width="200"> |

## Features

- Add, edit, search, and delete warranties offline. Filter active, expiring, and expired records.
- See warranties due within 30 calendar days. The warranty remains valid through its end date.
- Attach, replace, preview, or remove a JPEG, PNG, or WebP receipt of up to 8 MB.
- Keep receipt bytes, product names, and store names encrypted at rest using AES-256-GCM.
- See status counters, a days-left label on every card, and the soonest expiry first.
- Switch between English and Turkish and between system, light, and dark themes.
- Use the same Material 3 interface on phones and tablets, with labeled controls and system text scaling.

## Design and theming

The interface uses Material 3 with an indigo and violet brand palette defined in `lib/core/theme.dart`. One `vaultTheme(Brightness)` function builds both the light and dark themes, so buttons, cards, inputs, chips, dialogs, snack bars, and the date picker share the same shapes and colors.

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| Primary | `#4F46E5` | `#A5B4FC` | Buttons, selection, focus |
| Hero gradient | `#4F46E5` → `#7C3AED` | `#312E81` → `#5B21B6` | Dashboard header and logo |
| Success | `#15803D` | `#4ADE80` | Active warranties |
| Warning | `#B45309` | `#FBBF24` | Warranties due within 30 days |
| Danger | `#DC2626` | `#F87171` | Expired warranties |

Status colors live in the `VaultPalette` theme extension. Shared building blocks such as `VaultLogo`, `StatusPill`, `SectionCard`, `InfoRow`, and `EmptyState` are in `lib/core/widgets.dart`.

## Localization

The app ships with English and Turkish. Strings live in ARB files under `lib/l10n/`, with `app_en.arb` as the template, and `flutter gen-l10n` generates `AppLocalizations`. Dates use the active locale through `flutter_localizations`. The language follows the device unless one is chosen in Settings.

To add a language, for example German:

1. Copy `lib/l10n/app_en.arb` to `lib/l10n/app_de.arb`, set `"@@locale": "de"`, and translate the values. Keep the ICU plural syntax in `daysLeft` and `expiredAgo`.
2. Run `flutter gen-l10n`.
3. Accept the new code in `AppSettings.load` in `lib/core/settings.dart`, add a name string such as `german` to the ARB files, and add a row to the language list in the settings page in `lib/vault_app.dart`.

## Technology choices

| Technology | Role |
| --- | --- |
| Flutter and Dart | A typed, shared app with Material 3 and generated ARB localization. |
| Provider | Tracks warranty list state and settings through explicit `ChangeNotifier` objects. |
| get_it and go_router | Resolve application dependencies at startup and define the add, detail, edit, and settings routes. |
| sqflite and sqflite_common_ffi | Support indexed local date ordering and transactions. FFI runs SQLite in host tests. |
| cryptography and flutter_secure_storage | Authenticate encrypted content and store the encryption key in the platform's secure storage. |
| image_picker and shared_preferences | Select user-provided receipt images and persist theme and language preferences. |

## Architecture

```mermaid
flowchart TD
    UI["Flutter screens and go_router"] --> VM["Provider controller"]
    VM --> REPO["WarrantyRepository and typed results"]
    DATA["SQLite repository"] -. implements .-> REPO
    DATA --> DB[("SQLite warranty index and encrypted payloads")]
    DATA --> FILES["Encrypted receipt files"]
    DATA --> CIPHER["AES-256-GCM"]
    DI["get_it composition root"] --> DATA
    DI --> KEY["Platform secure storage"]
    KEY --> CIPHER
```

```text
.
├── .github/workflows/ci.yml
├── android/
├── ios/
├── docs/screenshots/
├── integration_test/warranty_flow_test.dart
├── lib/
│   ├── core/            # theme, shared widgets, settings, bootstrap
│   ├── features/warranties/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── l10n/            # app_en.arb, app_tr.arb
│   ├── main.dart
│   └── vault_app.dart
├── test/
├── tool/check_coverage.dart
├── pubspec.yaml
└── pubspec.lock
```

## Database and storage

First launch creates schema version 1 and a random encryption key in platform secure storage. The app uses its application support directory for `warranty_vault.db` and the `receipts/` folder. The application runs without server credentials or Internet access.

| `warranties` column | SQLite type | Purpose |
| --- | --- | --- |
| `id` | `TEXT PRIMARY KEY NOT NULL` | Generated warranty ID. |
| `expires_on` | `INTEGER NOT NULL` | Calendar date encoded at UTC midnight for stable indexing. |
| `payload` | `BLOB NOT NULL` | Authenticated encryption of the product and store fields. |
| `receipt_id` | `TEXT UNIQUE` | Optional ID of the encrypted receipt file. |

The `warranties_expiry` index orders by `(expires_on, id)`. IDs and expiry dates are readable metadata. Authentication binds each encrypted record to its ID, expiry date, and attachment reference. Attachment replacement writes the new encrypted file before committing the database reference. After commit, the obsolete file is removed. Startup reconciles unreferenced files left by interrupted writes.

## Install and run

Use Flutter **3.47.7** and Dart **3.13.5**. Set up an Android SDK and emulator or connect an Android device. iOS requires macOS and Xcode.

```bash
git clone https://github.com/yunusemrekayadev/warranty-vault.git
cd warranty-vault
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter devices
flutter run
```

For iOS hardware, select your development team for the Runner target in Xcode. The Android APK produced by CI is a debug preview. A store release requires platform signing.

## Tests and CI

```bash
flutter analyze
flutter test --coverage
dart run tool/check_coverage.dart
flutter test integration_test -d emulator-5554
flutter build apk --debug
```

Use the ID reported by `flutter devices` if your Android emulator has a different ID. Unit tests cover date boundaries, file limits, authenticated encryption, and SQLite persistence and recovery. Widget tests cover form validation, filtering, error recovery, and locale switching. The Android integration test exercises the add, view, edit, and delete flow against real SQLite and encrypted files with a controlled image picker.

GitHub Actions runs formatting, analysis, tests, an application line coverage gate of **60%**, and an Android debug build. For a successful push or manual run on a portfolio branch, the preview job records the build under the matching GitHub Environment. Download the APK from that run's **Artifacts** section.

| Branch and GitHub Environment | Role |
| --- | --- |
| `dev` | Integrate feature changes. |
| `test` | Verify a candidate build before merging to `main`. |
| `main` | Keep the portfolio's verified baseline. |

Use Conventional Commits, for example `feat: add warranty details` or `fix: preserve receipt on edit`.

## Engineering skills demonstrated

Feature-first architecture, dependency inversion, encrypted on-device persistence across SQLite and the filesystem, calendar-date modeling, localized responsive Flutter UI, and CI with automated quality gates.

## Roadmap

- Optional expiry notifications scheduled on the device.
- Encrypted export and restore with a recovery passphrase.

## License

[MIT](LICENSE)
