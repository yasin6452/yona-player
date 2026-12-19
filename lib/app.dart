import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'core/dark_mode.dart';
import 'main.dart' show rootNavigatorKey;
import 'screens/shell_screen.dart';

/// ریشه‌ی اپلیکیشن Lull.
class LullApp extends StatelessWidget {
  const LullApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // ناوبر ریشه — دیالوگ‌های مجوز از دل سرویس‌ها از این کلید نمایش می‌یابند.
      navigatorKey: rootNavigatorKey,
      title: 'yona Player',
      debugShowCheckedModeBanner: false,
      // کل اپ راست‌به‌چپ (فارسی)
      builder: (context, child) {
        final controller = context.watch<DarkModeController>();
        final platformDark =
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final dark = controller.isDark(platformDark: platformDark);

        Widget app = Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
        // حالت تیره: کل خروجی از فیلتر تیره رد می‌شود (dark_mode.dart)
        if (dark) {
          app = ColorFiltered(colorFilter: kDarkFilter, child: app);
        }
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: DarkScope(dark: dark, child: app),
        );
      },
      theme: _theme(),
      home: const ShellScreen(),
    );
  }

  static ThemeData _theme() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Vazirmatn',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        primary: AppColors.accent,
        surface: AppColors.surface,
      ),
    );
    return base.copyWith(
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13.5,
          color: AppColors.ink,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        contentTextStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          color: AppColors.onDark,
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
    );
  }
}
