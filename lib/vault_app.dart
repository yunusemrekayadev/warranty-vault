import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/bootstrap.dart';
import 'core/settings.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'features/warranties/domain/warranty_repository.dart';
import 'features/warranties/presentation/dashboard.dart';
import 'features/warranties/presentation/vault_controller.dart';
import 'features/warranties/presentation/warranty_pages.dart';
import 'l10n/app_localizations.dart';

class VaultApp extends StatefulWidget {
  const VaultApp({required this.services, super.key});
  final GetIt services;

  @override
  State<VaultApp> createState() => _VaultAppState();
}

class _VaultAppState extends State<VaultApp> {
  late final _router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const Dashboard()),
      GoRoute(path: '/new', builder: (context, state) => const WarrantyForm()),
      GoRoute(
        path: '/warranty/:id',
        builder: (context, state) =>
            WarrantyRoute(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) =>
                WarrantyRoute(id: state.pathParameters['id']!, editing: true),
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const _SettingsPage(),
      ),
    ],
    errorBuilder: (context, _) => VaultPage(
      title: context.strings.appTitle,
      child: TextButton(
        onPressed: () => context.go('/'),
        child: Text(context.strings.back),
      ),
    ),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: widget.services<AppSettings>()),
      Provider<PickReceipt>.value(value: widget.services<PickReceipt>()),
      ChangeNotifierProvider(
        create: (_) =>
            VaultController(widget.services<WarrantyRepository>())..load(),
      ),
    ],
    child: Consumer<AppSettings>(
      builder: (context, settings, _) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
        theme: vaultTheme(Brightness.light),
        darkTheme: vaultTheme(Brightness.dark),
        themeMode: settings.theme,
        locale: settings.locale,
        onGenerateTitle: (context) => context.strings.appTitle,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
}

class _SettingsPage extends StatefulWidget {
  const _SettingsPage();

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  bool busy = false;

  Future<void> _update(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.strings.storageError)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final settings = context.watch<AppSettings>();
    return VaultPage(
      title: s.settings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<ThemeMode>(
            initialValue: settings.theme,
            decoration: InputDecoration(labelText: s.theme),
            items: [
              DropdownMenuItem(value: ThemeMode.system, child: Text(s.system)),
              DropdownMenuItem(value: ThemeMode.light, child: Text(s.light)),
              DropdownMenuItem(value: ThemeMode.dark, child: Text(s.dark)),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) _update(() => settings.setTheme(value));
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: settings.locale?.languageCode ?? 'system',
            decoration: InputDecoration(labelText: s.language),
            items: [
              DropdownMenuItem(value: 'system', child: Text(s.system)),
              DropdownMenuItem(value: 'en', child: Text(s.english)),
              DropdownMenuItem(value: 'tr', child: Text(s.turkish)),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) _update(() => settings.setLocale(value));
                  },
          ),
          const SizedBox(height: 24),
          Text(s.privacy),
        ],
      ),
    );
  }
}
