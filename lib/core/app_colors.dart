import 'package:flutter/material.dart';

/// پالت رنگ ثابت Lull — استخراج‌شده از طرح مرجع (اسکرین‌شات اینستاگرام).
///
/// تم: نئومورفیسم روشن با تک‌اکسنت نارنجی «مایع» + یک کارت تیره برای آلبوم.
class AppColors {
  AppColors._();

  // ---- سطح‌های خاکستری ----
  /// پس‌زمینه‌ی کلی: خاکستری گرم روشن.
  static const Color background = Color(0xFFE8EAEB);

  /// ته‌ی گرادیان پس‌زمینه.
  static const Color backgroundDark = Color(0xFFDCDEE0);

  /// سطح کارت‌های برجسته.
  static const Color surface = Color(0xFFECEEEF);

  /// سطح روشن‌تر (های‌لایت).
  static const Color surfaceAlt = Color(0xFFF0F1F2);

  /// سطح فرورفته (شیارها، اسلایدرها، جعبه‌ی جستجو).
  static const Color recessed = Color(0xFFE3E5E7);

  // ---- متن ----
  static const Color ink = Color(0xFF1A1C1E);
  static const Color inkSecondary = Color(0xFF8A8F94);

  // ---- کارت تیره‌ی آلبوم ----
  static const Color charcoal = Color(0xFF1E2022);
  static const Color charcoalLight = Color(0xFF26282A);
  static const Color onDark = Color(0xFFF2F3F4);
  static const Color onDarkSecondary = Color(0x99F2F3F4);

  // ---- اکسنت نارنجی «مایع» ----
  static const Color accent = Color(0xFFFF7A45);
  static const Color accentLight = Color(0xFFFF9A6B);
  static const Color accentGlow = Color(0xFFFFB490);
  static const Color accentDark = Color(0xFFF2602F);

  // ---- گرادیان‌های پرکاربرد ----
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentLight, accent],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [background, backgroundDark],
  );

  /// گرادیان آرت‌ورک جایگزین (وقتی آهنگ کاور ندارد).
  static const LinearGradient blobGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB08A), accent, accentDark],
  );
}
