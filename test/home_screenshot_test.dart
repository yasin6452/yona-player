// ----------------------------------------------------------------------
// اسکرین‌شات واقعی صفحه‌ی اصلی برای بازبینی چشمی.
// اجرا: flutter test test/home_screenshot_test.dart
// خروجی: build/screenshots/home_<phone>.png
// ----------------------------------------------------------------------
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lull_player/models/track.dart';
import 'package:lull_player/screens/home_screen.dart';
import 'package:lull_player/services/audio_controller.dart';
import 'package:lull_player/services/library_service.dart';
import 'package:lull_player/services/preferences_service.dart';
import 'package:lull_player/state/library_provider.dart';
import 'package:lull_player/state/player_provider.dart';

import 'home_layout_test.dart' show shellForTest;

const phones = <String, Size>{
  'pixel6': Size(412, 915),
  'narrow360x800': Size(360, 800),
  'small360x740': Size(360, 740),
};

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

  for (final entry in phones.entries) {
    testWidgets('screenshot ${entry.key}', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final recents = List.generate(6, (i) => _t(i + 1, 'آهنگ نمونه $i'));
      final favorites = List.generate(4, (i) => _t(100 + i, 'علاقه $i'));

      SharedPreferences.setMockInitialValues({
        'lull.recents': jsonEncode(recents.map((t) => t.toJson()).toList()),
        'lull.favorites':
            jsonEncode(favorites.map((t) => t.toJson()).toList()),
      });
      final prefs =
          PreferencesService(await SharedPreferences.getInstance());
      final controller = AudioController();
      final player =
          PlayerProvider(controller: controller, preferences: prefs);
      final library = LibraryProvider(
        library: LibraryService(),
        preferences: prefs,
        controller: controller,
      );
      controller.currentTrack.value = recents.first;

      final tree = MultiProvider(
        providers: [
          ChangeNotifierProvider<PlayerProvider>.value(value: player),
          ChangeNotifierProvider<LibraryProvider>.value(value: library),
        ],
        child: shellForTest(
          HomeScreen(onNavigate: (_) {}),
          phone: entry.value,
        ),
      );

      await tester.pumpWidget(tree);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      final outDir = Directory('build/screenshots');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final file = File('build/screenshots/home_${entry.key}.png');

      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('shot-boundary')),
        );
        final image = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await image
            .toByteData(format: ui.ImageByteFormat.png)
            .then((d) => d!.buffer.asUint8List());
        file.writeAsBytesSync(bytes);
      });

      // ignore: avoid_print
      print('SCREENSHOT saved ${file.path} '
          '(${file.lengthSync()} bytes)');
      expect(file.existsSync(), isTrue);

      // اجازه‌ی تکمیل کارهای ناهمگامِ واقعی (مجوز/کاور) قبل از dispose
      // تا notifyListeners بعد از dispose رخ ندهد.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump(const Duration(milliseconds: 100));
      library.dispose();
      await tester.pump(const Duration(milliseconds: 50));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
