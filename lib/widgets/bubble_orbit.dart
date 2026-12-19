import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// حباب‌های مداری دور کاور در حال پخش — امضای بصری تم «حباب مایع».
///
/// پنج حباب نارنجی روی یک مدار بیضی‌وار (کمی مایل) دور کاور
/// می‌چرخند؛ آن‌ها که در نیمه‌ی پایین مدارند از جلوی کاور و بقیه
/// از پشت آن رد می‌شوند (توهم سه‌بعدی). بسته به [front]، فقط
/// زیرمجموعه‌ی جلو یا عقب رسم می‌شود تا کاور بین دو لایه قرار گیرد.
class BubbleOrbit extends StatelessWidget {
  const BubbleOrbit({
    super.key,
    required this.size,
    required this.t,
    required this.front,
    this.pulse = 0,
    this.opacity = 1,
  });

  /// اندازه‌ی کاور (نه کادر بیضی).
  final double size;

  /// فاز مدار ۰..۱ (چرخه‌ی ~۸ ثانیه).
  final double t;

  /// لایه‌ی جلو یا عقب؟
  final bool front;

  /// نبض ۰..۱ (فاز تنفس تم).
  final double pulse;

  final double opacity;

  static const int _count = 5;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _OrbitPainter(this),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter(this.w);

  final BubbleOrbit w;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = canvasSize.center(Offset.zero);
    final rx = w.size * 0.58;
    final ry = w.size * 0.20;
    final tilt = -0.14; // شیفت ملایم مدار (پرسپکتیو)

    for (var i = 0; i < BubbleOrbit._count; i++) {
      final angle = w.t * 2 * math.pi + i * 2 * math.pi / BubbleOrbit._count;
      // تصحیح شیفت: بیضی حول مرکز کج می‌شود
      final x = math.cos(angle) * rx;
      final y = math.sin(angle) * ry;
      final tx = x * math.cos(tilt) - y * math.sin(tilt);
      final ty = x * math.sin(tilt) + y * math.cos(tilt);
      final pos = center + Offset(tx, ty);

      final inFront = math.sin(angle) > 0; // نیمه‌ی پایین مدار = جلو
      if (inFront != w.front) continue;

      final grow = i.isEven ? 1.0 : 0.72;
      final radius = w.size * (0.045 + 0.02 * grow) * (1 + 0.18 * w.pulse);
      final alpha = (0.38 + 0.42 * w.pulse) * w.opacity *
          (inFront ? 1.0 : 0.62);

      final rect = Rect.fromCircle(center: pos, radius: radius);
      final shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        colors: [AppColors.accentLight, AppColors.accent],
      ).createShader(rect);

      // هاله
      canvas.drawCircle(
        pos,
        radius * 1.9,
        Paint()
          ..color = AppColors.accentGlow.withValues(
            alpha: alpha * 0.35,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      // بدنه
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..shader = shader
          ..color = AppColors.accent.withValues(alpha: alpha),
      );
      // برق ژله‌ای
      canvas.drawCircle(
        pos.translate(-radius * 0.28, -radius * 0.32),
        radius * 0.28,
        Paint()..color = Colors.white.withValues(alpha: alpha * 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.w.t != w.t ||
      oldDelegate.w.pulse != w.pulse ||
      oldDelegate.w.front != w.front ||
      oldDelegate.w.opacity != w.opacity;
}

/// حباب‌های ریز «شامپاینی» که از لبه‌ی پایین کاور بالا می‌روند.
///
/// شش حباب کوچک با فازهای پلکانی کناره‌ی کاور را بالا می‌روند و
/// محو می‌شوند — فقط وقتی پخش جریان دارد.
class RisingBubbles extends StatelessWidget {
  const RisingBubbles({
    super.key,
    required this.size,
    required this.t,
    this.opacity = 1,
  });

  final double size;

  /// فاز صعود ۰..۱ (چرخه‌ی ~۲.۴ ثانیه).
  final double t;

  final double opacity;

  static const int _count = 6;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _RisePainter(this),
    );
  }
}

class _RisePainter extends CustomPainter {
  const _RisePainter(this.w);

  final RisingBubbles w;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = canvasSize.center(Offset.zero);
    final r = w.size / 2;

    for (var i = 0; i < RisingBubbles._count; i++) {
      final phase = (w.t + i / RisingBubbles._count) % 1.0;
      // زاویه‌ی شروع روی قوس پایینی (±۶۵°)
      final startAngle = math.pi / 2 +
          (i - (RisingBubbles._count - 1) / 2) * 0.36;
      // مسیر صعود: شعاع کمی دورتر می‌شود و بالا می‌رود
      final drift = phase * w.size * 0.42;
      final rad = r + w.size * 0.05 + drift * 0.35;
      final x = center.dx + math.cos(startAngle) * rad * 0.92;
      final y =
          center.dy + math.sin(startAngle) * rad - drift;

      final fadeIn = Curves.easeOut.transform(phase.clamp(0.0, 1.0));
      final fadeOut =
          1 - Curves.easeIn.transform(((phase - 0.6) / 0.4).clamp(0.0, 1.0));
      final alpha = 0.5 * fadeIn * fadeOut * w.opacity;
      if (alpha <= 0.01) continue;

      final bubbleR = w.size * (0.014 + 0.008 * (i % 3));
      canvas.drawCircle(
        Offset(x, y),
        bubbleR,
        Paint()
          ..color = AppColors.accentLight.withValues(alpha: alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RisePainter oldDelegate) =>
      oldDelegate.w.t != w.t || oldDelegate.w.opacity != w.opacity;
}

/// «حباب‌ترکیِ» تعویض آهنگ: انفجار نرم حباب‌های نارنجی از مرکز
/// کاور هنگام رفتن به آهنگ بعدی/قبلی.
class BubbleBurst extends StatelessWidget {
  const BubbleBurst({
    super.key,
    required this.progress,
    required this.direction,
  });

  /// پیشرفت ۰..۱؛ فقط ۰..۰.۵ اول رسم می‌شود.
  final double progress;

  /// +۱ = بعدی، -۱ = قبلی (کمی جهت‌دار می‌شود).
  final int direction;

  static const int _count = 12;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0 || progress >= 0.55) return const SizedBox.shrink();
    return CustomPaint(
      painter: _BurstPainter(this),
      willChange: false,
    );
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.w);

  final BubbleBurst w;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final size = canvasSize.shortestSide;
    final center = canvasSize.center(Offset.zero);
    final p = w.progress / 0.55; // ۰..۱ داخل پنجره‌ی رسم
    final ease = Curves.easeOutCubic.transform(p);
    final fade = (1 - Curves.easeIn.transform(p)).clamp(0.0, 1.0);

    for (var i = 0; i < BubbleBurst._count; i++) {
      // پخش دایره‌ای با کمی انحراف جهت‌دار
      final base = i / BubbleBurst._count * 2 * math.pi;
      final nudge = w.direction * 0.12 * math.sin(base * 2);
      final angle = base + nudge;
      final dist = size * (0.30 + 0.55 * ease) *
          (0.82 + 0.18 * ((i * 37) % 7) / 7);
      final pos = center +
          Offset(math.cos(angle), math.sin(angle)) * dist;

      final radius = size *
          (0.030 + 0.022 * ((i * 53) % 5) / 5) *
          (1 - 0.45 * ease);
      final alpha = 0.85 * fade;

      final rect = Rect.fromCircle(center: pos, radius: radius);
      final shader = const RadialGradient(
        colors: [AppColors.accentLight, AppColors.accentDark],
      ).createShader(rect);
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..shader = shader
          ..color = AppColors.accent.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.w.progress != w.progress ||
      oldDelegate.w.direction != w.direction;
}
