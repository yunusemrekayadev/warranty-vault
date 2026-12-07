import 'package:flutter/material.dart';

import 'core/bootstrap.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'l10n/app_localizations.dart';
import 'vault_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VaultStartup());
}

class VaultStartup extends StatefulWidget {
  const VaultStartup({super.key});

  @override
  State<VaultStartup> createState() => _VaultStartupState();
}

class _VaultStartupState extends State<VaultStartup> {
  late var _startup = bootstrap();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.data case final services?) {
        return VaultApp(services: services);
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: vaultTheme(Brightness.light),
        darkTheme: vaultTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VaultLogo(size: 72),
                    const SizedBox(height: 24),
                    if (snapshot.hasError) ...[
                      Text(
                        context.strings.storageError,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: () => setState(() => _startup = bootstrap()),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(context.strings.retry),
                      ),
                    ] else ...[
                      Text(
                        context.strings.loading,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const SizedBox(
                        width: 160,
                        child: LinearProgressIndicator(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
