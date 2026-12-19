import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// حلقه‌های هم‌مرکز «نفس‌کش» — انیمیشن آرام طرح مرجع
/// (کارت Breathe)؛ اینجا برای تایمر خواب استفاده می‌شود.
class SleepRipple extends StatefulWidget {
  const SleepRipple({
    super.key,
    required this.child,
    this.size = 130,
    this.active = false,
  });

  final Widget child;
  final double size;

  /// فعال = حلقه‌های نارنجی متحرک (تایمر در حال شمارش).
  final bool active;

  @override
  State<SleepRipple> createState() => _SleepRippleState();
}

class _SleepRippleState extends State<SleepRipple>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void initState() {
    super.initState();
    _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          return CustomPaint(
            painter: _RipplePainter(t: _ctrl.value, active: widget.active),
            child: child,
          );
        },
        child: Center(child: widget.child),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter({required this.t, required this.active});

  final double t;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = size.shortestSide / 2;

    // حلقه‌های ایستا (فرورفته)
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFA9ADB2).withValues(alpha: 0.4);
    for (final f in <double>[0.52, 0.74, 0.97]) {
      canvas.drawCircle(center, base * f, ringPaint);
    }

    // هسته‌ی نارنجی
    final core = Paint()
      ..shader = const RadialGradient(
        colors: [AppColors.accentGlow, AppColors.accent],
      ).createShader(Rect.fromCircle(center: center, radius: base * 0.16));
    canvas.drawCircle(center, base * 0.14, core);

    // حلقه‌های متحرک
    if (active) {
      for (var i = 0; i < 3; i++) {
        final phase = (t + i / 3) % 1.0;
        final r = base * (0.2 + 0.72 * phase);
        final opacity = (1 - phase) * 0.5;
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = AppColors.accent.withValues(alpha: opacity),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter oldDelegate) => true;
}
