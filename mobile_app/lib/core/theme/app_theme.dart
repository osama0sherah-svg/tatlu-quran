import 'package:flutter/material.dart';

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

/// حالة الوضع الحالي للتطبيق: نهاري أو ليلي
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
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
