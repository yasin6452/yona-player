import 'package:flutter/material.dart';

import '../services/preferences_service.dart';

/// حالت ظاهر برنامه.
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

/// همان تبدیل برای یک رنگ (برای وقتی که رنگ باید «بعد از فیلتر» چیز مشخصی شود).
Color darkTransform(Color c) {
  final r = c.r * 255, g = c.g * 255, b = c.b * 255;
  int ch(double v) => v.clamp(0, 255).round();
  return Color.fromARGB(
    (c.a * 255).round(),
    ch(kDarkMatrix[0] * r + kDarkMatrix[1] * g + kDarkMatrix[2] * b + 255),
    ch(kDarkMatrix[5] * r + kDarkMatrix[6] * g + kDarkMatrix[7] * b + 255),
    ch(kDarkMatrix[10] * r + kDarkMatrix[11] * g + kDarkMatrix[12] * b + 255),
  );
}

/// کنترل‌گر حالت ظاهر (سیستم / روشن / تیره) + حالت خواب، با ذخیره‌ی انتخاب.
class DarkModeController extends ChangeNotifier {
  DarkModeController(PreferencesService preferences)
      : _preferences = preferences,
        _mode = AppThemeMode
            .values[preferences.loadThemeModeIndex().clamp(0, 2).toInt()],
        _sleepMode = preferences.loadSleepMode();

  final PreferencesService _preferences;
  AppThemeMode _mode;

  /// حالت خواب: پوشش کم‌نور روی کل برنامه — برای قبل از خواب.
  bool _sleepMode;

  AppThemeMode get mode => _mode;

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

  /// روشن/خاموش‌کردن حالت خواب (کم‌نور شدن صفحه).
  Future<void> setSleepMode(bool value) async {
    if (value == _sleepMode) return;
    _sleepMode = value;
    notifyListeners();
    await _preferences.saveSleepMode(value);
  }
}

/// می‌گوید برنامه الان تیره است یا نه.
class DarkScope extends InheritedWidget {
  const DarkScope({super.key, required this.dark, required super.child});

  final bool dark;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DarkScope>()?.dark ?? false;

  @override
  bool updateShouldNotify(DarkScope oldWidget) => dark != oldWidget.dark;
}

/// فیلتر تیره‌ی سراسری را روی [child] خنثی می‌کند (رنگ‌ها مثل حالت روشن می‌مانند).
class UndoDark extends StatelessWidget {
  const UndoDark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!DarkScope.of(context)) return child;
    return DarkScope(
      dark: false, // داخلش دیگر نباید دوباره خنثی شود
      child: ColorFiltered(colorFilter: kDarkFilter, child: child),
    );
  }
}
