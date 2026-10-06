import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  // ─── Global Theme Mode Notifier ───────────────────────────────────────
  static final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier(ThemeMode.system);

  static const String _themePrefKey = 'app_theme_mode';

  /// Load persisted theme preference from SharedPreferences.
  /// Call this once during app startup (before runApp).
  static Future<void> loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_themePrefKey);
    switch (stored) {
      case 'light':
        themeNotifier.value = ThemeMode.light;
        break;
      case 'dark':
        themeNotifier.value = ThemeMode.dark;
        break;
      default:
        themeNotifier.value = ThemeMode.system;
    }
  }

  /// Persist theme preference and update the notifier so the entire
  /// MaterialApp rebuilds.
  static Future<void> setThemeMode(ThemeMode mode) async {
    themeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    switch (mode) {
      case ThemeMode.light:
        await prefs.setString(_themePrefKey, 'light');
        break;
      case ThemeMode.dark:
        await prefs.setString(_themePrefKey, 'dark');
        break;
      case ThemeMode.system:
        await prefs.setString(_themePrefKey, 'system');
        break;
    }
  }

  /// Helper: convert ThemeMode ↔ settings-screen key string
  static String themeModeToKey(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode keyToThemeMode(String key) {
    switch (key) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  // ─── Tonal Indigo Expressive Color System (Dark) ──────────────────────
  static const Color surface = Color(0xFF131318);
  static const Color surfaceDim = Color(0xFF131318);
  static const Color surfaceBright = Color(0xFF39393E);
  static const Color surfaceContainerLowest = Color(0xFF0E0E13);
  static const Color surfaceContainerLow = Color(0xFF1B1B22);
  static const Color surfaceContainer = Color(0xFF201F28);
  static const Color surfaceContainerHigh = Color(0xFF2A2933);
  static const Color surfaceContainerHighest = Color(0xFF353440);

  static const Color onSurface = Color(0xFFE4E1EC);
  static const Color onSurfaceVariant = Color(0xFFC7C5D0);

  static const Color primary = Color(0xFFC4C0FF);
  static const Color onPrimary = Color(0xFF26168F);
  static const Color primaryContainer = Color(0xFF483FB0);
  static const Color onPrimaryContainer = Color(0xFFE3DFFF);

  static const Color secondary = Color(0xFFC7C1EE);
  static const Color onSecondary = Color(0xFF302C4F);
  static const Color secondaryContainer = Color(0xFF464267);
  static const Color onSecondaryContainer = Color(0xFFB6B0DB);

  static const Color tertiary = Color(0xFFFAB97B);
  static const Color onTertiary = Color(0xFF4A2800);
  static const Color tertiaryContainer = Color(0xFFBE854B);
  static const Color onTertiaryContainer = Color(0xFF412200);

  static const Color error = Color(0xFFFFB4AB);
  static const Color onError = Color(0xFF690005);
  static const Color errorContainer = Color(0xFF93000A);

  static const Color outline = Color(0xFF918F9E);
  static const Color outlineVariant = Color(0xFF464552);

  // ─── Indigo seed used for both themes ─────────────────────────────────
  static const Color _seedColor = Color(0xFF483FB0);

  // ─── Dark Theme ───────────────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: surface,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: onSecondary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        tertiary: tertiary,
        onTertiary: onTertiary,
        tertiaryContainer: tertiaryContainer,
        onTertiaryContainer: onTertiaryContainer,
        error: error,
        onError: onError,
        errorContainer: errorContainer,
        onErrorContainer: Color(0xFFFFDAD6),
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
        surfaceDim: surfaceDim,
        surfaceBright: surfaceBright,
        surfaceContainerLowest: surfaceContainerLowest,
        surfaceContainerLow: surfaceContainerLow,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: onSurface),
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerHighest,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        labelStyle: TextStyle(
          color: primary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(color: outline),
        border: UnderlineInputBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
          borderSide: BorderSide(color: outlineVariant, width: 2),
        ),
        focusedBorder: UnderlineInputBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
    );
  }

  // ─── Light Theme ──────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        labelStyle: TextStyle(
          color: colorScheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(color: colorScheme.outline),
        border: UnderlineInputBorder(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
          borderSide: BorderSide(color: colorScheme.outlineVariant, width: 2),
        ),
        focusedBorder: UnderlineInputBorder(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
    );
  }
}
