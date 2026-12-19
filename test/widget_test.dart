// تست‌های سبکِ منطق خالص (بدون نیاز به پلاگین).
import 'package:flutter_test/flutter_test.dart';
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
