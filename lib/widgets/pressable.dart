import 'package:flutter/material.dart';

/// بازخورد لمسی یکسان برای همه‌ی کارت‌ها و دکمه‌های سفارشی:
///
///  • فشردن   ⇒ جمع‌شدن نرم (۱۱۰ms) تا حدود [squash] اندازه‌ی اصلی؛
///  • رهاکردن ⇒ برگشت فنریِ ژله‌ای (elasticOut) — هم‌خانواده‌ی
///    انیمیشنِ دکمه‌های پخش در صفحه‌ی «در حال پخش».
///
/// برای دکمه‌های گردِ خود صفحه‌ی پخش از `_SpringyButton` (نسخه‌ی
/// کامل‌تر داخل player_controls_row.dart) استفاده می‌شود؛ این ویجت
/// برای بقیه‌ی عناصر لمسی (کارت‌ها، کپسول‌ها، چیپ‌ها) است.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.squash = 0.10,
    this.enabled = true,
  });

  final Widget child;

  /// عمل لمس (اگر null باشد فقط انیمیشن اجرا می‌شود).
  final VoidCallback? onTap;

  /// میزان فرورفتگی هنگام فشردن (نسبت ۰..۱) — ۱۰٪ به‌روشنی دیده می‌شود.
  final double squash;

  /// غیرفعال = انیمیشن و ضربه نمی‌گیرد.
  final bool enabled;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(vsync: this);

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down() {
    _press.animateTo(
      1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
    );
  }

  void _up() {
    _press.animateBack(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _down() : null,
      onTapUp: widget.enabled ? (_) => _up() : null,
      onTapCancel: widget.enabled ? _up : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) {
          // در برگشتِ elasticOut مقدار لحظه‌ای منفی ⇒ اوجِ فنریِ
          // کوچک بالای اندازه‌ی اصلی — حس «قطره‌ی ژله‌ای».
          final scale = 1 - widget.squash * _press.value;
          return Transform.scale(scale: scale, child: child);
        },
        child: widget.child,
      ),
    );
  }
}
