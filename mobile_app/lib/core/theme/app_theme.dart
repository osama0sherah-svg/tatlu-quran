import 'package:flutter/material.dart';

import '../storage/local_store.dart';

class AppColors {
  AppColors._();

  static const Color deepPetrol = Color(0xFF092C35);
  static const Color primary = Color(0xFF10545A);
  static const Color turquoise = Color(0xFF27877D);
  static const Color gold = Color(0xFFD5B77C);
  static const Color darkGold = Color(0xFFA37E40);
  static const Color ivory = Color(0xFFFAF7EF);

  static const Color dayBackground = Color(0xFFF5F7F4);
  static const Color dayCard = Color(0xFFFFFFFF);
  static const Color dayTextSecondary = Color(0xFF617C75);

  static const Color nightBackground = Color(0xFF071D23);
  static const Color nightCard = Color(0xFF0D2B32);
  static const Color nightText = Color(0xFFE8E4DA);
  static const Color nightTextSecondary = Color(0xFFA4BFBA);
  static const Color nightAccent = Color(0xFF51B8A7);
}

/// اسم عائلة الخط المعلنة في pubspec.yaml
const String kAppFontFamily = 'Tajawal';

const String _themeModeKey = 'app_theme_mode_v1';

/// حالة الوضع الحالي للتطبيق: نهاري أو ليلي أو تلقائي
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

bool _themeModeSaverAttached = false;

/// يُستدعى مرة واحدة في main بعد LocalStore.init().
/// يقرأ الوضع المحفوظ، ويحفظ أي تغيير لاحق تلقائيًا.
void loadSavedThemeMode() {
  themeModeNotifier.value =
      _themeModeFromString(LocalStore.getString(_themeModeKey));

  if (!_themeModeSaverAttached) {
    themeModeNotifier.addListener(_saveThemeMode);
    _themeModeSaverAttached = true;
  }
}

void _saveThemeMode() {
  LocalStore.setString(
    _themeModeKey,
    _themeModeToString(themeModeNotifier.value),
  );
}

ThemeMode _themeModeFromString(String? value) {
  return switch (value) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };
}

String _themeModeToString(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
  };
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: kAppFontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.gold,
        surface: AppColors.dayCard,
      ),
      scaffoldBackgroundColor: AppColors.dayBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.dayBackground,
        foregroundColor: AppColors.deepPetrol,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: kAppFontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        primary: AppColors.nightAccent,
        secondary: AppColors.gold,
        surface: AppColors.nightCard,
      ),
      scaffoldBackgroundColor: AppColors.nightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.nightBackground,
        foregroundColor: AppColors.nightText,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }
}
