import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tatlu_quran/core/storage/local_store.dart';
import 'package:tatlu_quran/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('saved theme mode is restored and later changes are persisted', () async {
    SharedPreferences.setMockInitialValues({'app_theme_mode_v1': 'system'});
    await LocalStore.init();

    final preferences = await SharedPreferences.getInstance();
    loadSavedThemeMode();

    expect(themeModeNotifier.value, ThemeMode.system);

    themeModeNotifier.value = ThemeMode.dark;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(preferences.getString('app_theme_mode_v1'), 'dark');

    themeModeNotifier.value = ThemeMode.light;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(preferences.getString('app_theme_mode_v1'), 'light');
  });
}
