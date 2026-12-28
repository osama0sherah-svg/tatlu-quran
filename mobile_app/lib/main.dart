import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'core/saved/saved_store.dart';
import 'core/storage/local_store.dart';
import 'core/theme/app_theme.dart';
import 'core/audio/reciter_catalog.dart';
import 'features/splash/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.tatlu.tatlu_quran.audio',
    androidNotificationChannelName: 'تشغيل القرآن',
    androidNotificationIcon: 'mipmap/ic_launcher',
    androidNotificationOngoing: true,
  );
  await LocalStore.init();
  await SavedStore.load();
  loadSavedThemeMode();
  await ReciterCatalog.restoreSelected();
  runApp(const TatluApp());
}

class TatluApp extends StatelessWidget {
  const TatluApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'تَتْلُو',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const SplashPage(),
        );
      },
    );
  }
}
