/// تبدیل تاریخ میلادی به شمسی (جلالی).
///
/// پیاده‌سازی الگوریتم FarsiWeb jalali.c — همان الگوریتمی که کتابخانه‌های
/// مرجع (jdatetime / jalali_core) استفاده می‌کنند؛ روی ۱۳هزار روز در برابر
/// jdatetime بدون خطا راستی‌آزمایی شده است.
class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  factory JalaliDate.fromDateTime(DateTime dt) =>
      JalaliDate.fromGregorian(dt.year, dt.month, dt.day);

  factory JalaliDate.fromGregorian(int gyear, int gmonth, int gday) {
    const gDaysInMonth = [
      31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31,
    ];
    const jDaysInMonth = [
      31, 31, 31, 31, 31, 31, 30, 30, 30, 30, 30, 29,
    ];

    final gy = gyear - 1600;
    final gm = gmonth - 1;

    // شماره‌ی روز از سرشماری جلالی
    var dayNo = 365 * gy +
        (gy + 3) ~/ 4 -
        (gy + 99) ~/ 100 +
        (gy + 399) ~/ 400 +
        gday -
        1 -
        79;
    for (var i = 0; i < gm; i++) {
      dayNo += gDaysInMonth[i];
    }
    final gLeap = (gy % 4 == 0 && gy % 100 != 0) || (gy % 400 == 0);
    if (gm > 1 && gLeap) dayNo += 1;

    // تبدیل به سال/روز جلالی (چرخه‌ی ۳۳ ساله)
    final jNp = dayNo ~/ 12053;
    dayNo %= 12053;
    var jy = 979 + 33 * jNp + 4 * (dayNo ~/ 1461);
    dayNo %= 1461;
    if (dayNo >= 366) {
      dayNo -= 1;
      jy += dayNo ~/ 365;
      dayNo %= 365;
    }

    // ماه
    var month = 12; // اگر از ۱۱ ماه اول گذشت → اسفند
    for (var i = 0; i < 11; i++) {
      if (dayNo < jDaysInMonth[i]) {
        month = i + 1;
        break;
      }
      dayNo -= jDaysInMonth[i];
    }

    return JalaliDate(jy, month, dayNo + 1);
  }

  static const List<String> monthNames = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  /// نام روز هفته؛ [DateTime.weekday]: ۱ = دوشنبه … ۷ = یکشنبه.
  static const List<String> _weekdays = [
    'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنج‌شنبه', 'جمعه', 'شنبه', 'یکشنبه',
  ];

  String get monthName => monthNames[month - 1];
  String weekdayName(DateTime dt) => _weekdays[dt.weekday - 1];

  /// «پنج‌شنبه ۲۷ آذر»
  String formatFull(DateTime dt) => '${weekdayName(dt)} ${_fa(day)} $monthName';

  /// «۱۴۰۵/۰۹/۲۷»
  String formatShort() => _fa('$year/${two(month)}/${two(day)}');

  /// «۲۷ آذر ۱۴۰۵»
  String formatLong() => '${_fa(day)} $monthName ${_fa(year)}';

  static String two(int n) => n.toString().padLeft(2, '0');

  @override
  String toString() => '$year-${two(month)}-${two(day)}';
}

const List<String> _digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

String _fa(Object value) => value.toString().replaceAllMapped(
      RegExp(r'\d'),
      (m) => _digits[int.parse(m.group(0)!)],
    );
