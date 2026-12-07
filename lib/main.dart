import 'package:flutter/material.dart';

import 'core/bootstrap.dart';
import 'core/strings.dart';
import 'core/theme.dart';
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: vaultTheme(Brightness.light),
        darkTheme: vaultTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Builder(
                    builder: (context) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.strings.storageError,
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _startup = bootstrap()),
                            child: Text(context.strings.retry),
                          ),
                        ],
                      ),
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
