import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings({this._preferences, this.theme = ThemeMode.system, this.locale});

  final SharedPreferencesAsync? _preferences;
  ThemeMode theme;
  Locale? locale;

  static Future<AppSettings> load() async {
    final preferences = SharedPreferencesAsync();
    final theme = await preferences.getString('theme');
    final language = await preferences.getString('language');
    return AppSettings(
      preferences: preferences,
      theme: ThemeMode.values.firstWhere(
        (mode) => mode.name == theme,
        orElse: () => ThemeMode.system,
      ),
      locale: switch (language) {
        'en' || 'tr' => Locale(language!),
        _ => null,
      },
    );
  }

  Future<void> setTheme(ThemeMode value) async {
    await _preferences?.setString('theme', value.name);
    theme = value;
    notifyListeners();
  }

  Future<void> setLocale(String language) async {
    await _preferences?.setString('language', language);
    locale = language == 'system' ? null : Locale(language);
    notifyListeners();
  }
}
