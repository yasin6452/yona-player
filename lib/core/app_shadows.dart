import 'package:flutter/material.dart';

import 'app_colors.dart';

/// مجموعه‌ی سایه‌های نئومورفیک Lull.
///
/// قاعده‌ی تم: نور از بالا-چپ می‌آید؛ پس هر سطح برجسته یک سایه‌ی سفید
/// به سمت بالا-چپ و یک سایه‌ی خاکستری به سمت پایین-راست دارد.
class AppShadows {
  AppShadows._();

  /// سطح برجسته (کارت معمولی).
  static List<BoxShadow> raised({double blur = 16, double offset = 6}) => [
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.9),
          offset: Offset(-offset, -offset),
          blurRadius: blur,
        ),
        BoxShadow(
          color: const Color(0xFFA9ADB2).withValues(alpha: 0.5),
          offset: Offset(offset, offset),
          blurRadius: blur,
        ),
      ];

  /// نسخه‌ی کوچک‌تر برای دکمه‌ها و چیپ‌ها.
  static List<BoxShadow> small({double blur = 10, double offset = 4}) =>
      raised(blur: blur, offset: offset);

  /// کارت تیره‌ی آلبوم: عمق بیشتر، نور ملایم.
  static List<BoxShadow> dark({double blur = 22, double offset = 8}) => [
        BoxShadow(
          color: const Color(0xFF9CA1A6).withValues(alpha: 0.45),
          offset: Offset(offset, offset),
          blurRadius: blur,
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.6),
          offset: Offset(-offset * 0.6, -offset * 0.6),
          blurRadius: blur,
        ),
      ];

  /// هاله‌ی نارنجی برای عناصر گرادیانی (کپسول‌ها و دکمه‌ی پخش).
  static List<BoxShadow> glow({double blur = 16, double offset = 5}) => [
        BoxShadow(
          color: AppColors.accentGlow.withValues(alpha: 0.55),
          offset: Offset(offset * 0.4, offset),
          blurRadius: blur,
        ),
      ];
}
