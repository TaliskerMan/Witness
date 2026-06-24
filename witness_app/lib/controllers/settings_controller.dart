import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController with ChangeNotifier {
  SettingsController(this._prefs);
  final SharedPreferences _prefs;

  // Theme Mode
  ThemeMode get themeMode {
    final modeString = _prefs.getString('themeMode') ?? 'system';
    switch (modeString) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> updateThemeMode(ThemeMode? newMode) async {
    if (newMode == null || newMode == themeMode) return;
    
    String modeString = 'system';
    if (newMode == ThemeMode.dark) modeString = 'dark';
    if (newMode == ThemeMode.light) modeString = 'light';
    
    await _prefs.setString('themeMode', modeString);
    notifyListeners();
  }

  // Font Size (8 to 19)
  double get fontSize {
    final size = _prefs.getDouble('fontSize') ?? 14.0;
    return size.clamp(8.0, 19.0);
  }

  Future<void> updateFontSize(double newSize) async {
    final safeSize = newSize.clamp(8.0, 19.0);
    if (safeSize == fontSize) return;
    
    await _prefs.setDouble('fontSize', safeSize);
    notifyListeners();
  }
}
