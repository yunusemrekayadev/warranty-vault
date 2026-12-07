import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/bootstrap.dart';
import 'core/settings.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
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
      child: EmptyState(
        title: context.strings.missing,
        icon: Icons.explore_off_outlined,
        action: FilledButton.tonalIcon(
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back_rounded),
          label: Text(context.strings.back),
        ),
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
    final theme = Theme.of(context);
    final settings = context.watch<AppSettings>();
    final language = settings.locale?.languageCode ?? 'system';
    return VaultPage(
      title: s.settings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionCard(
            title: s.appearance,
            subtitle: s.themeHelp,
            icon: Icons.palette_outlined,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto_outlined),
                  label: Text(s.system),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined),
                  label: Text(s.light),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(s.dark),
                ),
              ],
              selected: {settings.theme},
              onSelectionChanged: busy
                  ? null
                  : (value) => _update(() => settings.setTheme(value.first)),
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: s.language,
            subtitle: s.languageHelp,
            icon: Icons.translate_rounded,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              children: [
                for (final (code, label, badge) in [
                  ('system', s.system, null),
                  ('en', s.english, 'EN'),
                  ('tr', s.turkish, 'TR'),
                ])
                  _LanguageTile(
                    label: label,
                    badge: badge,
                    selected: language == code,
                    onTap: busy || language == code
                        ? null
                        : () => _update(() => settings.setLocale(code)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: s.privacyTitle,
            icon: Icons.lock_outline_rounded,
            child: Text(
              s.privacy,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.label,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        selected: selected,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: selected
              ? colors.primary
              : colors.surfaceContainerHighest,
          foregroundColor: selected ? colors.onPrimary : colors.onSurface,
          child: badge == null
              ? const Icon(Icons.phone_android_rounded, size: 18)
              : Text(
                  badge!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: selected ? colors.onPrimary : colors.onSurface,
                  ),
                ),
        ),
        title: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            color: selected ? colors.primary : colors.onSurface,
          ),
        ),
        trailing: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: selected
              ? Icon(Icons.check_circle_rounded, color: colors.primary)
              : Icon(
                  Icons.circle_outlined,
                  color: colors.outline,
                  key: const ValueKey('off'),
                ),
        ),
      ),
    );
  }
}
