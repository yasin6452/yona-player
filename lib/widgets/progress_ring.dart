import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// حلقه‌ی پیشرفت «آنالوگ» مثل صفحه‌ی تایمر طرح مرجع:
/// دور تیک‌های ساعت + قوس گرادیانی + عقربه‌ی ظریف + محتوای مرکزی.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.size,
    required this.progress,
    this.child,
    this.showTicks = true,
    this.showHand = true,
    this.stroke = 10,
    this.tickColor,
    this.arcColors = const [AppColors.accentLight, AppColors.accent],
  });

  final double size;
  final double progress;
  final Widget? child;
  final bool showTicks;
  final bool showHand;
  final double stroke;
  final Color? tickColor;
  final List<Color> arcColors;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: clamped,
          stroke: stroke,
          showTicks: showTicks,
          showHand: showHand,
          tickColor: tickColor,
          arcColors: arcColors,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.stroke,
    required this.showTicks,
    required this.showHand,
    this.tickColor,
    required this.arcColors,
  });

  final double progress;
  final double stroke;
  final bool showTicks;
  final bool showHand;
  final Color? tickColor;
  final List<Color> arcColors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2 - 14;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // ریل زمینه (فرورفته)
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFDCDEE0);
    canvas.drawCircle(center, radius, trackPaint);

    // قوس پیشرفت گرادیانی
    if (progress > 0.002) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: arcColors,
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, arcPaint);
    }

    // تیک‌های ساعت (۱۲ عدد مثل طرح مرجع)
    if (showTicks) {
      final tickPaint = Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = tickColor ??
            const Color(0xFF9CA1A6).withValues(alpha: 0.55);
      final from = radius + stroke / 2 + 4;
      final to = radius + stroke / 2 + 9;
      for (var i = 0; i < 12; i++) {
        final a = i / 12 * math.pi * 2;
        canvas.drawLine(
          center + Offset(math.cos(a), math.sin(a)) * from,
          center + Offset(math.cos(a), math.sin(a)) * to,
          tickPaint,
        );
      }
    }

    // عقربه (هم‌جهت با قوس پیشرفت)
    if (showHand) {
      final handPaint = Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1A1C1E).withValues(alpha: 0.4);
      final a = -math.pi / 2 + math.pi * 2 * progress;
      canvas.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * (radius * 0.14),
        center + Offset(math.cos(a), math.sin(a)) * (radius * 0.44),
        handPaint,
      );
      canvas.drawCircle(center, 3.2, handPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.stroke != stroke ||
      oldDelegate.showTicks != showTicks ||
      oldDelegate.showHand != showHand;
}
