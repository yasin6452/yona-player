// تست‌های سبکِ منطق خالص (بدون نیاز به پلاگین).
import 'package:flutter/material.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:lull_player/core/dark_mode.dart';
import 'package:lull_player/core/formatters.dart';
import 'package:lull_player/core/jalali_date.dart';
import 'package:lull_player/models/track.dart';

void main() {
  group('JalaliDate', () {
    test('تاریخ معروف ۱۸ دسامبر ۲۰۲۶ = ۲۷ آذر ۱۴۰۵', () {
      final j = JalaliDate.fromDateTime(DateTime(2026, 12, 18));
      expect(j.year, 1405);
      expect(j.month, 9);
      expect(j.day, 27);
    });

    test('نوروز ۱۴۰۳ = ۲۰ مارس ۲۰۲۴', () {
      final j = JalaliDate.fromDateTime(DateTime(2024, 3, 20));
      expect(j.year, 1403);
      expect(j.month, 1);
      expect(j.day, 1);
    });

    test('آخرین روز سال کبیسه شمسی ۱۳۹۹ = ۲۰ مارس ۲۰۲۱', () {
      final j = JalaliDate.fromDateTime(DateTime(2021, 3, 20));
      expect(j.year, 1399);
      expect(j.month, 12);
      expect(j.day, 30);
    });
  });

  group('formatters', () {
    test('قالب زمان m:ss', () {
      expect(formatDuration(const Duration(minutes: 7, seconds: 5)), '7:05');
      expect(formatDuration(const Duration(seconds: 59)), '0:59');
      expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '62:03');
      expect(formatDuration(Duration.zero), '0:00');
    });

    test('اعداد فارسی', () {
      expect(toFaDigits('1405/09/27'), '۱۴۰۵/۰۹/۲۷');
    });

    test('ارقام فارسی/عربی → لاتین (ورودی تایمر خواب)', () {
      expect(toEnDigits('۲۵'), '25');
      expect(toEnDigits('١٢٣٤٥'), '12345'); // ارقام عربی
      expect(toEnDigits(' ۹۰ '), ' 90 ');
      expect(toEnDigits(''), '');
    });
  });

  group('پوسته‌ی رنگی (dark_mode)', () {
    // رنگ‌های اصلیِ بدون سرریز (roundtrip باید دقیق باشد)
    const samples = <Color>[
      Color(0xFFE8EAEB), // پس‌زمینه
      Color(0xFF1A1C1E), // متن اصلی
      Color(0xFF8A8F94), // متن ثانویه
      Color(0xFF1E2022), // کارت زغالی
      Color(0xFFE3E5E7), // فرورفته
    ];

    test('فیلتر تیره‌ی Liquid دو بار پشت‌سرهم = هیچ کاری', () {
      for (final c in samples) {
        expect(darkTransform(darkTransform(c)), c);
      }
    });

    test('ماتریس Aurora-روشن: فیلتر سپس معکوس = رنگ اصلی', () {
      for (final c in samples) {
        final fwd = matrixColor(kAuroraLightMatrix, c);
        final back = matrixColor(kAuroraLightInverseMatrix, fwd);
        expect((back.r - c.r).abs() < 0.005, isTrue,
            reason: 'R mismatch for $c -> $fwd -> $back');
        expect((back.g - c.g).abs() < 0.005, isTrue);
        expect((back.b - c.b).abs() < 0.005, isTrue);
      }
    });

    test('ماتریس Aurora-تیره: فیلتر سپس معکوس = رنگ اصلی', () {
      for (final c in samples) {
        final fwd = matrixColor(kAuroraDarkMatrix, c);
        final back = matrixColor(kAuroraDarkInverseMatrix, fwd);
        expect((back.r - c.r).abs() < 0.005, isTrue,
            reason: 'R mismatch for $c -> $fwd -> $back');
        expect((back.g - c.g).abs() < 0.005, isTrue);
        expect((back.b - c.b).abs() < 0.005, isTrue);
      }
    });

    test('خروجی Aurora هم‌خانواده‌ی قالب SONA است (مشکی-بنفش + نیلی)', () {
      final bg = matrixColor(kAuroraDarkMatrix, const Color(0xFFE8EAEB));
      expect(bg.r, lessThan(bg.b), reason: 'پس‌زمینه‌ی تیره باید مایل به بنفش باشد');
      expect(bg.b, lessThan(64), reason: 'پس‌زمینه باید مشکی باشد');
      final accent = matrixColor(kAuroraDarkMatrix, const Color(0xFFFF7A45));
      expect(accent.b, greaterThan(200), reason: 'اکسنت تیره باید روشن و سرخود باشد');
      expect(accent.r, lessThan(160));
      expect(accent.g, greaterThan(accent.r),
          reason: 'اکسنت باید نیلی (g>r) مثل SONA #5B6CF0 باشد، نه بنفش');
    });
  });

  group('Track', () {
    test('from/to JSON', () {
      const t = Track(
        id: 42,
        title: 'Baran',
        artist: 'Koorosh',
        album: 'LP',
        durationMs: 210000,
        data: '/storage/emulated/0/Music/a.mp3',
      );
      final restored = Track.fromJson(t.toJson());
      expect(restored.id, 42);
      expect(restored.title, 'Baran');
      expect(restored.duration.inSeconds, 210);
      expect(restored, t);
    });
  });
}
