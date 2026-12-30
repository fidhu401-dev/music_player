
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static const String _themeKey = 'is_dark_theme';

  static final ValueNotifier<bool> isDark =
      ValueNotifier<bool>(true);

  static Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    isDark.value = prefs.getBool(_themeKey) ?? true;
  }

  static Future<void> toggleTheme(bool value) async {
    isDark.value = value;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, value);
  }

  static ThemeData get darkTheme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF080811),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF941BFF),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFF5F5FA),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF941BFF),
      ),
    );
  }
}
