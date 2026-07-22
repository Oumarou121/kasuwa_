import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:flutter/material.dart';
import 'package:kasuwa/Models/userSettings.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode? _themeMode;

  ThemeMode get themeMode => _themeMode ?? ThemeMode.dark;

  void setTheme(String theme) {
    switch (theme) {
      case 'light':
        _themeMode = ThemeMode.light;
        break;
      case 'dark':
        _themeMode = ThemeMode.dark;
        break;
      default:
        _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> loadSettingsFromFirebase(
    String uid,
    BuildContext context,
  ) async {
    final db = DatabaseService(uid);

    String? storedTheme = await db.getUserSetting("theme");
    String? storedLang = await db.getUserSetting("language");

    if (storedTheme != null &&
        ['light', 'dark', 'system'].contains(storedTheme)) {
      setTheme(storedTheme);
    } else {
      setTheme('system');
    }

    if (storedLang != null && UserSettings.languages.containsKey(storedLang)) {
      final selectedCode = UserSettings.languages[storedLang]!;
      if (context.mounted) {
        await context.setLocale(Locale(selectedCode));
      }
    }
  }
}
