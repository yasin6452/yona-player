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
        final theming = controller.activeTheming(dark: dark);

        Widget app = Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
        // فیلتر پوسته/تیرگی: در Liquid-روشن هیچ فیلتری لازم نیست (همان
        // طراحی اصلی)؛ در بقیه حالات کل خروجی از فیلتر رد می‌شود (dark_mode.dart)
        if (theming.filter != null) {
          app = ColorFiltered(colorFilter: theming.filter!, child: app);
        }
        // حالت خواب: پوشش کم‌نور روی کل برنامه — لمس‌ها رد می‌شوند
        // و همه‌چیز مثل قبل کار می‌کند، فقط صفحه برای چشم آرام‌تر است.
        app = Stack(
          children: [
            app,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOut,
                  opacity: controller.sleepMode ? 1 : 0,
                  child: const ColoredBox(
                    color: Color(0x73000000),
                  ),
                ),
              ),
            ),
          ],
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: DarkScope(
            dark: dark,
            undoFilter: theming.undo,
            preTransform: theming.preTransform,
            skinNeutralizer: theming.skinNeutralizer,
            child: app,
          ),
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
