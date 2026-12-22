// ----------------------------------------------------------------------
// تست چیدمان صفحه‌ی اصلی — اندازه‌گیری واقعی ارتفاع محتوا در ابعاد گوشی
//
// این هارنس:
//   ۱) فونت واقعی Vazirmatn را لود می‌کند (متریک متن مثل دستگاه واقعی)؛
//   ۲) وضعیت واقعی کاربر را شبیه‌سازی می‌کند (آهنگ‌های اخیر + علاقه‌مندی)؛
//   ۳) صفحه‌ی اصلی را داخل همان اسکلت واقعی (مینی‌پلیر + جای منو) پمپ می‌کند؛
//   ۴) ارتفاع محتوا و میزان اسکرول را گزارش می‌دهد و بدون overflow بودن
//      را بررسی می‌کند.
// ----------------------------------------------------------------------
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lull_player/core/app_colors.dart';
import 'package:lull_player/models/track.dart';
import 'package:lull_player/screens/home_screen.dart';
import 'package:lull_player/services/audio_controller.dart';
import 'package:lull_player/services/library_service.dart';
import 'package:lull_player/services/preferences_service.dart';
import 'package:lull_player/state/library_provider.dart';
import 'package:lull_player/state/player_provider.dart';
import 'package:lull_player/widgets/mini_player.dart';

/// ترک نمونه برای شبیه‌سازی وضعیت واقعی کاربر.
Track _t(int id, String title) => Track(
      id: id,
      title: title,
      artist: 'خواننده‌ی نمونه',
      album: 'آلبوم نمونه',
      durationMs: 180000 + id * 1000,
      data: '/storage/emulated/0/Music/$id.mp3',
    );

/// ارتفاع نوار وضعیت فرضی دستگاه (لبه‌ی بالای صفحه).
const double kStatusBarHeight = 34;

/// ابعاد منطقی گوشی‌های رایج: [عرض، ارتفاع].
const kCommonPhones = <String, Size>{
  'pixel6-412x915': Size(412, 915),
  'pixel5-393x851': Size(393, 851),
  'narrow-360x800': Size(360, 800),
  'small-360x740': Size(360, 740),
};

Widget shellForTest(Widget home, {Size phone = const Size(412, 915)}) =>
    _shell(home, phone: phone);

/// شل واقعی اپ: مینی‌پلیر + جای منوی پایین — با ارتفاع صریحِ گوشی تا
/// چیدمان مستقل از کپک‌های متریک پنجره‌ی تست باشد.
Widget _shell(Widget home, {Size phone = const Size(412, 915)}) {
  return Builder(builder: (context) {
    final real = MediaQueryData.fromView(View.of(context));
    return MediaQuery(
      data: real.copyWith(
        padding: real.padding.copyWith(top: kStatusBarHeight),
        viewPadding: real.viewPadding.copyWith(top: kStatusBarHeight),
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Vazirmatn',
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.accent,
            primary: AppColors.accent,
            surface: AppColors.surface,
          ),
        ),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: phone.width,
          maxWidth: phone.width,
          minHeight: phone.height,
          maxHeight: phone.height,
          child: RepaintBoundary(
            key: const Key('shot-boundary'),
            child: Scaffold(
              extendBody: true,
              backgroundColor: AppColors.background,
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Expanded(child: home),
                    const MiniPlayer(),
                    const SizedBox(height: 86),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  });
}

/// pumping صفحه + برگرداندن متریک اسکرول صفحه‌ی اصلی.
Future<({double contentHeight, double viewport, Object? exception})>
    _pumpHomeAndGetMetrics(
  WidgetTester tester, {
  required Size phone,
  required List<Track> recents,
  required List<Track> favorites,
  Future<void> Function()? inspect,
}) async {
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
  // شبیه‌سازی وضعیت پخش بدون پلتفرم: ترک جاری مستقیم ست می‌شود.
  if (recents.isNotEmpty) {
    controller.currentTrack.value = recents.first;
  }

  final tree = MultiProvider(
    providers: [
      ChangeNotifierProvider<PlayerProvider>.value(value: player),
      ChangeNotifierProvider<LibraryProvider>.value(value: library),
    ],
    child: _shell(
      HomeScreen(onNavigate: (_) {}),
      phone: phone,
    ),
  );
  // پمپ اول درخت را می‌سازد؛ پمپ‌های بعدی به «خودتنظیم» صفحه‌ی اصلی
  // فرصت می‌دهند تا کامل جا شود (حداکثر ۷ گام اصلاح اندازه).
  await tester.pumpWidget(tree);
  await tester.pumpWidget(tree);
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }

  final exception = tester.takeException();
  final homeCtx = tester.element(find.byType(HomeScreen).first);
  // ignore: avoid_print
  print('MQ size at measure=${MediaQuery.sizeOf(homeCtx)}');

  // اسکرول‌ویو صفحه‌ی اصلی (تنها اسکرول‌ویو این درخت).
  final scrollViews = find.byType(SingleChildScrollView);
  double contentHeight = -1;
  double viewport = -1;
  if (tester.any(scrollViews)) {
    // اولین Scrollable عمودیِ اسکرول‌ویو صفحه‌ی اصلی
    // (نوار «گوش دوباره» هم اسکرول افقی خودش را دارد).
    final scrollableFinder = find
        .descendant(
          of: scrollViews.first,
          matching: find.byType(Scrollable),
        )
        .first;
    final state = tester.state<ScrollableState>(scrollableFinder);
    contentHeight =
        state.position.maxScrollExtent + state.position.viewportDimension;
    viewport = state.position.viewportDimension;
  }

  // بازرسی اختیاری قبل از تخریب Providerها (مثلاً خواندن اندازه‌ی متن‌ها).
  if (inspect != null) {
    await inspect();
  }

  // پاکسازی «داخل» بدنه‌ی تست: بررسی تایمرهای معلق قبل از
  // addTearDown انجام می‌شود؛ تایمر ۲۰ثانیه‌ایِ اسکن خودکار باید همین‌جا
  // کنسل شود وگرنه تست با «Timer is still pending» می‌شکند.
  library.dispose();

  return (
    contentHeight: contentHeight,
    viewport: viewport,
    exception: exception,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // همه‌ی وزن‌های واقعی فونت پروژه — متریک متن مثل دستگاه واقعی.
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

  group('اندازه‌گیری چیدمان صفحه‌ی اصلی', () {
    for (final entry in kCommonPhones.entries) {
      testWidgets('[$entry.key] محتوا جا می‌شود و المان‌ها دیده می‌شوند',
          (tester) async {
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final recents = List.generate(6, (i) => _t(i + 1, 'آهنگ نمونه $i'));
        final favorites = List.generate(4, (i) => _t(100 + i, 'علاقه $i'));

        final m = await _pumpHomeAndGetMetrics(
          tester,
          phone: entry.value,
          recents: recents,
          favorites: favorites,
        );

        // هیچ خطای رندر (overflow / Layout) نباید رخ داده باشد.
        expect(m.exception, isNull,
            reason: '[$entry.key] خطای رندر: ${m.exception}');

        // المان‌های کلیدی باید در درخت باشند.
        expect(find.text('حالت رانندگی'), findsOneWidget);
        expect(find.text('ملودی فای'), findsOneWidget);
        expect(find.text('سانگ‌سرا'), findsOneWidget);
        expect(find.text('علاقه‌مندی‌ها'), findsOneWidget);
        expect(
            find.textContaining('یونا پلیر'), findsWidgets,
            reason: 'امضای سازنده باید باشد');

        // گزارش متریک برای تنظیم چیدمان.
        // ignore: avoid_print
        print('[$entry.key] viewport=${m.viewport.toStringAsFixed(1)} '
            'content=${m.contentHeight.toStringAsFixed(1)} '
            'overflow=${(m.contentHeight - m.viewport).toStringAsFixed(1)}');

        if (entry.key == 'small-360x740') {
          // گوشی‌های خیلی کوتاه: اسکرول ملایم مجاز است (شبکه‌ی ایمنی) —
          // همین که صفحه رندر شده و خطای چیدمان ندارد کافی است.
        } else {
          // روی گوشی‌های رایج، صفحه باید بدون هیچ اسکرولی کامل جا شود.
          expect(m.contentHeight, lessThanOrEqualTo(m.viewport + 0.5),
              reason: '[$entry.key] محتوا باید بدون اسکرول جا شود');
        }
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  });

  group('اندازه‌های واکنش‌گرا — متناسب با هر موبایل', () {
    /// همان منطق سلامِ صفحه‌ی اصلی (برای پیدا کردن Text مربوطه).
    String greetingNow() {
      final h = DateTime.now().hour;
      if (h < 5) return 'شب آرام';
      if (h < 12) return 'صبح بخیر';
      if (h < 17) return 'ظهر بخیر';
      if (h < 20) return 'عصر بخیر';
      return 'شب بخیر';
    }

    Future<double> greetingFontSize(WidgetTester tester, Size phone) async {
      double? size;
      await _pumpHomeAndGetMetrics(
        tester,
        phone: phone,
        recents: List.generate(6, (i) => _t(i + 1, 'آهنگ نمونه $i')),
        favorites: List.generate(4, (i) => _t(100 + i, 'علاقه $i')),
        inspect: () async {
          final text = tester.widget<Text>(find.text(greetingNow()));
          size = text.style?.fontSize;
        },
      );
      expect(size, isNotNull,
          reason: 'متن سلام باید سبک با اندازه‌ی صریح داشته باشد');
      return size!;
    }

    testWidgets('روی گوشی بزرگ‌تر، عناصر باید بزرگ‌تر باشند', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final big = await greetingFontSize(tester, const Size(412, 915));
      final small = await greetingFontSize(tester, const Size(360, 800));

      // ignore: avoid_print
      print('responsive: big(412x915)=$big small(360x800)=$small');
      expect(big, greaterThan(small),
          reason: 'اندازه‌ها باید متناسب با ابعاد هر گوشی بزرگ/کوچک شوند');
      expect(big, greaterThan(15.0),
          reason: 'روی گوشی بزرگ، المان‌ها نباید ریز باشند');
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
