import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/dark_mode.dart';
import 'services/audio_controller.dart';
import 'services/library_service.dart';
import 'services/preferences_service.dart';
import 'state/library_provider.dart';
import 'state/player_provider.dart';
import 'state/playlists_provider.dart';

/// صفحه‌ی نمایش خطا (به‌جای صفحه‌ی سفید) برای عیب‌یابی.
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp(this.error);

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              'Startup error:\n\n$error',
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> main() async {
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // خطاهای رسم ویجت‌ها را به‌جای صفحه‌ی خالی نشان بده
    ErrorWidget.builder = (details) => Material(
          color: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Text(
              details.exceptionAsString(),
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        );

    try {
      final prefs = await SharedPreferences.getInstance();
      final preferences = PreferencesService(prefs);
      final library = LibraryService();

      // راه‌اندازی سرویس پخش (اعلان اندروید + کنترل از هدفون)
      final audio = await AudioService.init(
        builder: () => AudioController()..artworkLoader = library.artworkBytes,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.example.lull_player.playback',
          androidNotificationChannelName: 'پخش موزیک',
          androidNotificationChannelDescription:
              'کنترل پخش موزیک yona Player در نوار اعلان',
          // آیکن تک‌رنگ کوچک نوار اعلان
          androidNotificationIcon: 'drawable/ic_stat_yona',
          notificationColor: Color(0xFFFF7A45),
          // اعلان با توقف موقت پخش نماند و با لمس، اپ باز شود
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: false,
          androidNotificationClickStartsActivity: true,
          androidShowNotificationBadge: true,
        ),
      );

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => DarkModeController(preferences),
            ),
            Provider<LibraryService>.value(value: library),
            Provider<PreferencesService>.value(value: preferences),
            Provider<AudioController>.value(value: audio),
            ChangeNotifierProvider(
              create: (_) => PlayerProvider(
                controller: audio,
                preferences: preferences,
              ),
              lazy: false,
            ),
            ChangeNotifierProvider(
              create: (_) => LibraryProvider(
                library: library,
                preferences: preferences,
                controller: audio,
              ),
              lazy: false,
            ),
            ChangeNotifierProvider(
              create: (context) => PlaylistsProvider(
                preferences: preferences,
                player: context.read<PlayerProvider>(),
              ),
              lazy: false,
            ),
          ],
          child: const LullApp(),
        ),
      );
    } catch (e, st) {
      runApp(_StartupErrorApp('$e\n\n$st'));
    }
  }, (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
  });
}
