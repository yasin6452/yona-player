import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/dark_mode.dart';
import 'services/audio_controller.dart';
import 'services/download_service.dart';
import 'services/library_service.dart';
import 'services/permissions_service.dart';
import 'services/preferences_service.dart';
import 'state/library_provider.dart';
import 'state/player_provider.dart';
import 'state/playlists_provider.dart';

/// کلید ناوبری ریشه — برای نمایش دیالوگ‌های مجوز از دل سرویس‌ها
/// (بدون BuildContext). باید پیش از runApp مقداردهی شود.
final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>();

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

    // خطاهای رسم ویجت‌ها را به‌جای صفحه‌ی خالی نشان بده؛
    // در نسخه‌ی release جزئیات خطا نشان داده نمی‌شود (امنیت).
    ErrorWidget.builder = (details) => Material(
          color: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Text(
              kDebugMode
                  ? details.exceptionAsString()
                  : 'در نمایش این بخش خطایی پیش آمد',
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        );

    try {
      final prefs = await SharedPreferences.getInstance();
      final preferences = PreferencesService(prefs);
      final library = LibraryService();

      // مجوزهای «سلامت پخش»: اعلان (نوار اعلان/قفل) و استثنای باتری
      // (دوام پخش در پس‌زمینه روی MIUI/HyperOS).
      PermissionsService.init(
        preferences: preferences,
        navigatorKey: rootNavigatorKey,
      );
      await PermissionsService.instance.ensureNotificationAtStartup();

      // راه‌اندازی سرویس پخش (اعلان اندروید + کنترل از هدفون)
      final audio = await AudioService.init(
        builder: () => AudioController()..artworkLoader = library.artworkBytes,
        // (بدون const: ارزیابی ثابتِ Color در برخی نسخه‌های آنالایزر خطا می‌دهد)
        config: AudioServiceConfig(
          androidNotificationChannelId: 'com.example.lull_player.playback',
          androidNotificationChannelName: 'پخش موزیک',
          androidNotificationChannelDescription:
              'کنترل پخش موزیک yona Player در نوار اعلان',
          // آیکن تک‌رنگ کوچک نوار اعلان
          androidNotificationIcon: 'drawable/ic_stat_yona',
          notificationColor: Color(0xFFFF7A45),
          // اعلان «چسبیده» می‌ماند: نه سوایپ می‌شود (که سرویس را می‌کشد)
          // و نه با توقف موقت حذف می‌شود.
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: false,
          androidNotificationClickStartsActivity: true,
          androidShowNotificationBadge: true,
        ),
      );

      // ساخت دستی providerها تا دکمه‌ی پخش بتواند در اولین ورود به اپ
      // (وقتی هنوز چیزی لود نشده) کل کتابخانه را شروع کند.
      final playerProvider = PlayerProvider(
        controller: audio,
        preferences: preferences,
      );
      final libraryProvider = LibraryProvider(
        library: library,
        preferences: preferences,
        controller: audio,
      );
      playerProvider.defaultTracksProvider = () => libraryProvider.allTracks;

      // مدیر دانلود منابع آنلاین (ملودی فای/سانگ‌سرا) — هر فایل موفق
      // به Music/Yona می‌رود و کتابخانه خودش را تازه می‌کند.
      final downloadsProvider = DownloadsProvider()
        ..onSaved = (path) => libraryProvider.refresh();

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => DarkModeController(preferences),
            ),
            Provider<LibraryService>.value(value: library),
            Provider<PreferencesService>.value(value: preferences),
            Provider<AudioController>.value(value: audio),
            ChangeNotifierProvider.value(value: playerProvider),
            ChangeNotifierProvider.value(value: libraryProvider),
            ChangeNotifierProvider.value(value: downloadsProvider),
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
      // در release جزئیات استک درز نمی‌کند — فقط پیام عمومی
      runApp(
        _StartupErrorApp(
          kDebugMode ? '$e\n\n$st' : 'برنامه راه‌اندازی نشد — دوباره امتحان کنید',
        ),
      );
    }
  }, (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
  });
}
