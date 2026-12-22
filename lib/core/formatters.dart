/// ابزارهای قالب‌بندی زمان و اعداد.
library;

const List<String> _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// تبدیل ارقام لاتین به فارسی: «1405» → «۱۴۰۵».
String toFaDigits(String input) => input.replaceAllMapped(
      RegExp(r'\d'),
      (m) => _faDigits[int.parse(m.group(0)!)],
    );

/// تبدیل ارقام فارسی/عربی به لاتین: «۲۵» → «25» (برای ورودی عددی کاربر).
String toEnDigits(String input) => input
    .replaceAllMapped(RegExp('[۰-۹]'), (m) => '${_faDigits.indexOf(m.group(0)!)}')
    .replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m.group(0)!)}',
    );

/// قالب m:ss برای مدت‌زمان‌ها (مثل «7:05» طرح مرجع).
String formatDuration(Duration d) {
  var total = d.inSeconds;
  if (total < 0) total = 0;
  final minutes = total ~/ 60;
  final seconds = total % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// قالب h:mm:ss برای آهنگ‌های بلندتر از یک ساعت.
String formatDurationLong(Duration d) {
  var total = d.inSeconds;
  if (total < 0) total = 0;
  if (total >= 3600) {
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return formatDuration(d);
}

/// ساعت «9:40» با فرمت ۱۲ ساعته طرح مرجع.
String formatClock(DateTime dt) {
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  return '$hour12:${dt.minute.toString().padLeft(2, '0')}';
}

/// «ق.ظ» یا «ب.ظ».
String meridiemFa(DateTime dt) => dt.hour < 12 ? 'ق.ظ' : 'ب.ظ';
