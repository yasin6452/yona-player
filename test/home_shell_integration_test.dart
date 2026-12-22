// ----------------------------------------------------------------------
// تست انتگراسیون: صفحه‌ی اصلی داخل «شل واقعی» اپ (ShellScreen با
// IndexedStack، مینی‌پلیر و منوی پایین) — همان ترکیب main.dart.
//
// بررسی‌ها:
//   • رندر کامل بدون هیچ خطای چیدمان (overflow)؛
//   • هر چهار تب ساخته می‌شوند و صفحه‌ی اصلی بالا می‌آید؛
//   • المان‌های کلیدی صفحه‌ی اصلی دیده می‌شوند.
// ----------------------------------------------------------------------
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lull_player/core/dark_mode.dart';
import 'package:lull_player/models/track.dart';
import 'package:lull_player/screens/shell_screen.dart';
import 'package:lull_player/services/audio_controller.dart';
import 'package:lull_player/services/download_service.dart';
import 'package:lull_player/services/library_service.dart';
import 'package:lull_player/services/preferences_service.dart';
import 'package:lull_player/state/library_provider.dart';
import 'package:lull_player/state/player_provider.dart';
import 'package:lull_player/state/playlists_provider.dart';

/// ترک نمونه برای شبیه‌سازی وضعیت واقعی کاربر.
Track _t(int id, String title) => Track(
      id: id,
      title: title,
      artist: 'خواننده‌ی نمونه',
      album: 'آلبوم نمونه',
      durationMs: 180000 + id * 1000,
      data: '/storage/emulated/0/Music/$id.mp3',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('Vazirmatn');
    for (final name in [
      'Vazirmatn-Regular.ttf',
      'Vazirmatn-Medium.ttf',
      'Vazirmatn-SemiBold.ttf',
      'Vazirmatn-Bold.ttf',
    ]) {
      final bytes = File('assets/fonts/$name').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  testWidgets('صفحه‌ی اصلی داخل شل واقعی رندر می‌شود', (tester) async {
    final recents = List.generate(6, (i) => _t(i + 1, 'آهنگ نمونه $i'));
    final favorites = List.generate(4, (i) => _t(100 + i, 'علاقه $i'));
    SharedPreferences.setMockInitialValues({
      'lull.recents': jsonEncode(recents.map((t) => t.toJson()).toList()),
      'lull.favorites': jsonEncode(favorites.map((t) => t.toJson()).toList()),
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final controller = AudioController();
    final player = PlayerProvider(controller: controller, preferences: prefs);
    final library = LibraryProvider(
      library: LibraryService(),
      preferences: prefs,
      controller: controller,
    );
    controller.currentTrack.value = recents.first;

    final tree = Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Vazirmatn',
          scaffoldBackgroundColor: Colors.white,
        ),
        home: MultiProvider(
          providers: [
            Provider<LibraryService>.value(value: LibraryService()),
            Provider<PreferencesService>.value(value: prefs),
            Provider<AudioController>.value(value: controller),
            ChangeNotifierProvider<DarkModeController>(
              create: (_) => DarkModeController(prefs),
            ),
            ChangeNotifierProvider<PlayerProvider>.value(value: player),
            ChangeNotifierProvider<LibraryProvider>.value(value: library),
            ChangeNotifierProvider<DownloadsProvider>(
              create: (_) => DownloadsProvider(),
            ),
            ChangeNotifierProvider(
              create: (context) => PlaylistsProvider(
                preferences: prefs,
                player: context.read<PlayerProvider>(),
              ),
              lazy: false,
            ),
          ],
          child: const ShellScreen(),
        ),
      ),
    );

    await tester.pumpWidget(tree);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // تب پیش‌فرض = خانه
    expect(find.text('حالت رانندگی'), findsOneWidget);
    expect(find.text('ملودی فای'), findsOneWidget);
    expect(find.text('سانگ‌سرا'), findsOneWidget);
    expect(find.text('گوش دوباره'), findsOneWidget);
    // منوی پایین
    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('تنظیمات'), findsOneWidget);
    // مینی‌پلیر با ترک جاری
    expect(find.text('آهنگ نمونه 0'), findsWidgets);

    final ex = tester.takeException();
    expect(ex, isNull, reason: 'خطای رندر در شل واقعی: $ex');

    library.dispose();
    await tester.pump(const Duration(milliseconds: 50));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
