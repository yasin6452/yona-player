import 'package:flutter/material.dart';

import '../services/preferences_service.dart';

/// پوسته‌ی ظاهری برنامه — از تنظیمات انتخاب می‌شود.
enum AppSkin {
  /// تم پیش‌فرض: نئومورفیسم مایع، خاکستری گرم + اکسنت نارنجی.
  liquid,

  /// تم دوم «Aurora» (قالب فیگمای SONA): یخی-نیلی در حالت روشن،
  /// مشکی-بنفش با اکسنت نیلی در حالت تیره.
  aurora,
}

/// حالت روشن/تیره برنامه.
enum AppThemeMode { system, light, dark }

/// ماتریس «معکوس‌کردن روشنایی + چرخش رنگ ۱۸۰°».
///
/// کل برنامه با پالت روشن طراحی شده؛ در حالت تیره، خروجی نهایی از این فیلتر
/// رد می‌شود: خاکستری‌های روشن تیره می‌شوند و نارنجی «نارنجی» می‌ماند
/// (کمی عمیق‌تر). چون این فیلتر دو بار پشت‌سرهم اعمال شود برابر «هیچ کاری» است،
/// هر جا نخواهیم رنگی تغییر کند (کاور آهنگ، حالت رانندگی) دوباره اعمالش می‌کنیم.
const List<double> kDarkMatrix = <double>[
  0.574, -1.430, -0.144, 0, 255, //
  -0.426, -0.430, -0.144, 0, 255, //
  -0.426, -1.430, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
];

const ColorFilter kDarkFilter = ColorFilter.matrix(kDarkMatrix);

// ---------------------------------------------------------------------
// تم دوم «Aurora» — قالب فیگمای SONA
//
// پالت هدف از اسکرین‌شات‌های SONA (که کاربر فرستاد) استخراج شد:
//   اکسنت اصلی #5B6CF0 (نیلی) · اکسنت دوم #8A63F5 (بنفش)
//   زمینه #121212..#1A1122 (مشکی با ته‌رنگ بنفش)
//
// ماتریس‌ها با scripts/aurora_sona_tune.py حل و راستی‌آزمایی شدند
// (جست‌وجوی ساختاریافته θ×بایاس با جریمه‌ی سلامت؛ خروجی‌ها:
//   روشن = CoolTint . H222  → زمینه یخی #E6EAF3، اکسنت #748EFF
//   تیره  = SonaBias . kDark . H222 → زمینه #15121B، اکسنت #5166F7)
// خطای رفت‌وبرگشتِ تیره: ۴/۲۵۵ (بهتر از دوبرابر نسخه‌ی قبلی).
//
// «معکوس»ها وارونِ جبریِ دقیق هستند؛ ماتریس hueRotate طبق spec رنگی
// (چیرک 0.927/0.928) گروه چرخشیِ کامل نیست، پس معکوس‌ها را با
// inverse() دقیق می‌سازیم؛ فقط KeepHue عمداً R(-222) می‌کارد که
// «چرخش رنگ» را خنثی کند و روشن/تیره را نگه دارد (خطا ~0.001).
// UndoDark آن‌ها را داخل ناحیه‌ی محافظت‌شده اعمال می‌کند تا کاورها و
// کارت زغالی رنگ اصلی‌شان را نگه دارند.
// ---------------------------------------------------------------------

const List<double> kAuroraLightMatrix = <double>[
  -0.225432, 1.695456, -0.487024, 0, 0, //
  0.275604, 0.409525, 0.314870, 0, 0, //
  0.924833, 0.790958, -0.685790, 0, 5, //
  0, 0, 0, 1, 0,
];

const List<double> kAuroraLightInverseMatrix = <double>[
  -0.523657, 0.768354, 0.724661, 0, -3.623304, //
  0.474553, 0.597889, -0.062499, 0, 0.312496, //
  -0.158858, 1.725751, -0.553004, 0, 2.765018, //
  0, 0, 0, 1, 0,
];

const List<double> kAuroraDarkMatrix = <double>[
  -0.674698, 0.302635, -0.657937, 0, 261.650, //
  -0.153114, -1.041860, 0.174974, 0, 256.100, //
  0.472179, -0.663037, -0.809143, 0, 263, //
  0, 0, 0, 1, 0,
];

const List<double> kAuroraDarkInverseMatrix = <double>[
  -0.913354, -0.648673, 0.602401, 0, 246.672751, //
  0.039306, -0.815795, -0.208374, 0, 253.443119, //
  -0.565201, 0.289952, -0.713594, 0, 261.303357, //
  0, 0, 0, 1, 0,
];

const ColorFilter kAuroraLightFilter = ColorFilter.matrix(kAuroraLightMatrix);
const ColorFilter kAuroraLightUndo =
    ColorFilter.matrix(kAuroraLightInverseMatrix);
const ColorFilter kAuroraDarkFilter = ColorFilter.matrix(kAuroraDarkMatrix);
const ColorFilter kAuroraDarkUndo = ColorFilter.matrix(kAuroraDarkInverseMatrix);

/// معکوسِ فقط «چرخش رنگ» تم آرورا — [KeepHue] با آن، رنگ‌های معنایی
/// (مثل قرمز دکمه‌ی حذف) را در هر دو پوسته اصلی نگه می‌دارد؛ روشن/تیره
/// همچنان رویشان اعمال می‌شود.
const List<double> kHueNeutralMatrix = <double>[
  -0.514380, 0.767920, 0.746460, 0, 0, //
  0.466976, 0.596882, -0.063858, 0, 0, //
  -0.155316, 1.724777, -0.569461, 0, 0, //
  0, 0, 0, 1, 0,
];

const ColorFilter kHueNeutralFilter = ColorFilter.matrix(kHueNeutralMatrix);

/// همان تبدیل برای یک رنگ (برای وقتی که رنگ باید «بعد از فیلتر» چیز مشخصی شود).
Color darkTransform(Color c) => matrixColor(kDarkMatrix, c);

/// پیش‌تبدیل کارت زغالی در تم آرورا (حالت روشن) — رنگ پس از فیلتر سراسری
/// همان رنگ ورودی می‌ماند.
Color auroraLightUndoColor(Color c) => matrixColor(kAuroraLightInverseMatrix, c);

/// پیش‌تبدیل کارت زغالی در تم آرورا (حالت تیره).
Color auroraDarkUndoColor(Color c) => matrixColor(kAuroraDarkInverseMatrix, c);

/// اعمال ماتریس ۲۰تایی ColorFilter روی یک رنگ — برای پیش‌تبدیل‌ها و تست‌ها.
Color matrixColor(List<double> m, Color c) {
  final r = c.r * 255, g = c.g * 255, b = c.b * 255;
  int ch(double v) => v.clamp(0, 255).round();
  return Color.fromARGB(
    (c.a * 255).round(),
    ch(m[0] * r + m[1] * g + m[2] * b + m[4]),
    ch(m[5] * r + m[6] * g + m[7] * b + m[9]),
    ch(m[10] * r + m[11] * g + m[12] * b + m[14]),
  );
}

/// فیلترها/تبدیل‌های فعالِ یک ترکیبِ (پوسته × روشن/تیره) — از
/// [DarkModeController.activeTheming] ساخته می‌شود و ریشه‌ی اپ مصرفش می‌کند.
class ActiveTheming {
  const ActiveTheming({
    this.filter,
    this.undo,
    this.preTransform,
    this.skinNeutralizer,
  });

  /// فیلتر سراسری که روی کل خروجی اپ اعمال می‌شود (null = بدون فیلتر).
  final ColorFilter? filter;

  /// وارونِ فیلتر فعال — UndoDark با آن ناحیه‌ها را «رنگ اصلی» نگه می‌دارد.
  final ColorFilter? undo;

  /// پیش‌تبدیل رنگ برای کارت زغالی (NeuStyle.dark) تا بعد از فیلتر سراسری
  /// همان رنگ طراحی‌شده بماند.
  final Color Function(Color)? preTransform;

  /// خنثی‌کننده‌ی «فقط چرخش رنگ پوسته» برای رنگ‌های معنایی (KeepHue).
  final ColorFilter? skinNeutralizer;
}

/// کنترل‌گر حالت ظاهر (پوسته + روشن/تیره) + حالت خواب، با ذخیره‌ی انتخاب.
class DarkModeController extends ChangeNotifier {
  DarkModeController(PreferencesService preferences)
      : _preferences = preferences,
        _mode = AppThemeMode
            .values[preferences.loadThemeModeIndex().clamp(0, 2).toInt()],
        _skin = AppSkin.values[preferences.loadSkinIndex().clamp(0, 1).toInt()],
        _sleepMode = preferences.loadSleepMode();

  final PreferencesService _preferences;
  AppThemeMode _mode;
  AppSkin _skin;

  /// حالت خواب: پوشش کم‌نور روی کل برنامه — برای قبل از خواب.
  bool _sleepMode;

  AppThemeMode get mode => _mode;

  /// پوسته‌ی انتخابی کاربر (پیش‌فرض: Liquid).
  AppSkin get skin => _skin;

  bool get sleepMode => _sleepMode;

  bool isDark({required bool platformDark}) => switch (_mode) {
        AppThemeMode.system => platformDark,
        AppThemeMode.light => false,
        AppThemeMode.dark => true,
      };

  Future<void> setMode(AppThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _preferences.saveThemeModeIndex(mode.index);
  }

  Future<void> setSkin(AppSkin skin) async {
    if (skin == _skin) return;
    _skin = skin;
    notifyListeners();
    await _preferences.saveSkinIndex(skin.index);
  }

  /// فیلتر/تبدیل‌های فعال برای این پوسته در این حالت روشن/تیره.
  ActiveTheming activeTheming({required bool dark}) {
    if (_skin == AppSkin.aurora) {
      if (dark) {
        return const ActiveTheming(
          filter: kAuroraDarkFilter,
          undo: kAuroraDarkUndo,
          preTransform: auroraDarkUndoColor,
          skinNeutralizer: kHueNeutralFilter,
        );
      }
      return const ActiveTheming(
        filter: kAuroraLightFilter,
        undo: kAuroraLightUndo,
        preTransform: auroraLightUndoColor,
        skinNeutralizer: kHueNeutralFilter,
      );
    }
    if (dark) {
      return const ActiveTheming(
        filter: kDarkFilter,
        undo: kDarkFilter,
        preTransform: darkTransform,
      );
    }
    return const ActiveTheming();
  }

  /// روشن/خاموش‌کردن حالت خواب (کم‌نور شدن صفحه).
  Future<void> setSleepMode(bool value) async {
    if (value == _sleepMode) return;
    _sleepMode = value;
    notifyListeners();
    await _preferences.saveSleepMode(value);
  }
}

/// می‌گوید برنامه الان تیره است یا نه + فیلترهای فعال را حمل می‌کند.
class DarkScope extends InheritedWidget {
  const DarkScope({
    super.key,
    required this.dark,
    required super.child,
    this.undoFilter,
    this.preTransform,
    this.skinNeutralizer,
  });

  final bool dark;

  /// وارونِ فیلتر فعال — UndoDark مصرفش می‌کند.
  final ColorFilter? undoFilter;

  /// پیش‌تبدیل رنگ برای کارت زغالی.
  final Color Function(Color)? preTransform;

  /// خنثی‌کننده‌ی چرخش رنگ پوسته — KeepHue مصرفش می‌کند.
  final ColorFilter? skinNeutralizer;

  static DarkScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DarkScope>();

  static bool of(BuildContext context) => maybeOf(context)?.dark ?? false;

  @override
  bool updateShouldNotify(DarkScope oldWidget) =>
      dark != oldWidget.dark ||
      undoFilter != oldWidget.undoFilter ||
      preTransform != oldWidget.preTransform ||
      skinNeutralizer != oldWidget.skinNeutralizer;
}

/// فیلتر فعال (تیرگی و/یا پوسته) را روی [child] خنثی می‌کند — کاور آهنگ‌ها،
/// محتوای کارت زغالی و… رنگ اصلی‌شان را نشان می‌دهند.
class UndoDark extends StatelessWidget {
  const UndoDark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = DarkScope.maybeOf(context);
    if (scope == null || scope.undoFilter == null) return child;
    // داخل این ناحیه هیچ فیلتری نباید دوباره خنثی شود
    return DarkScope(
      dark: false,
      undoFilter: null,
      preTransform: null,
      skinNeutralizer: null,
      child: ColorFiltered(colorFilter: scope.undoFilter!, child: child),
    );
  }
}

/// مثل [UndoDark]، ولی فقط وقتی برنامه واقعاً «تیره» است خنثی می‌کند —
/// برای صفحه‌هایی که پالت شب/روز خودشان را دارند (حالت رانندگی).
/// در حالت روشن، هر پوسته‌ای فعال باشد همان‌طور روی صفحه می‌ماند.
class UndoDarkWhenDark extends StatelessWidget {
  const UndoDarkWhenDark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = DarkScope.maybeOf(context);
    if (scope == null || !scope.dark || scope.undoFilter == null) return child;
    return DarkScope(
      dark: false,
      undoFilter: null,
      preTransform: null,
      skinNeutralizer: null,
      child: ColorFiltered(colorFilter: scope.undoFilter!, child: child),
    );
  }
}

/// «چرخش رنگ» پوسته‌ی آرورا را فقط از این تکه برمی‌دارد تا رنگ‌های معنایی
/// (قرمزِ دکمه‌ی حذف، نقطه‌ی پیش‌نمایش رنگ تم) در هر دو پوسته معنی خودشان را
/// نگه دارند؛ روشن/تیره همچنان اعمال می‌شود.
class KeepHue extends StatelessWidget {
  const KeepHue({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = DarkScope.maybeOf(context);
    if (scope == null || scope.skinNeutralizer == null) return child;
    return DarkScope(
      dark: scope.dark,
      undoFilter: null,
      preTransform: null,
      skinNeutralizer: null,
      child: ColorFiltered(colorFilter: scope.skinNeutralizer!, child: child),
    );
  }
}
