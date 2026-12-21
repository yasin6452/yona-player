import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// صحنه‌ی «حباب بترک» — انیمیشن تعویض آهنگ.
///
/// با تغییر آهنگ، حبابِ قدیمی با لرزشِ فزاینده تا آستانه‌ی ترکیدن باد می‌کند،
/// می‌ترکد: قطره‌های نارنجی/سفید به بیرون می‌پاشند و حلقه‌های شوک باز می‌شوند؛
/// سپس حبابِ آهنگ تازه به‌سرعت باد می‌کند، لرزش فنری می‌کند و سرجایش می‌نشیند.
/// جهت انفجار با دکمه‌ی «بعدی/قبلی» هم‌نواست.
class BubblePopStage extends StatefulWidget {
  const BubblePopStage({
    super.key,
    required this.trackKey,
    required this.direction,
    required this.child,
    this.duration = const Duration(milliseconds: 980),
  });

  /// کلید ترک (id) — تغییرش شروع‌کننده‌ی ترکیدن است.
  final Object trackKey;

  /// +۱ = آهنگ بعدی، -۱ = قبلی.
  final int direction;

  final Widget child;

  final Duration duration;

  @override
  State<BubblePopStage> createState() => _BubblePopStageState();
}

class _BubblePopStageState extends State<BubblePopStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  /// لحظه‌ی ترکیدن (سهمی از کل).
  static const double _kPopAt = 0.26;

  /// شروع بادکردن حباب تازه.
  static const double _kInflateFrom = 0.30;

  /// snapshot حباب قبلی برای انیمیشن خروج.
  Widget? _outgoing;
  Widget? _lastChild;
  int _dir = 1;

  @override
  void initState() {
    super.initState();
    _fx.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) setState(() => _outgoing = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant BubblePopStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackKey != widget.trackKey && _lastChild != null) {
      _dir = widget.direction >= 0 ? 1 : -1;
      _outgoing = _lastChild;
      _fx.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _lastChild = widget.child;

    if (_outgoing == null) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _fx,
      child: widget.child,
      builder: (context, incoming) {
        final p = _fx.value;

        // --- ۱) حباب قدیمی: بادکردن + لرزش فزاینده تا لحظه‌ی ترکیدن ---
        Widget? old;
        if (p < _kPopAt) {
          final w = p / _kPopAt; // ۰..۱
          final wobble =
              1 + 0.07 * math.sin(w * math.pi * 3) * w + 0.10 * w;
          final stretch = 1 + 0.06 * w * math.sin(w * math.pi);
          old = HeroMode(
            // snapshot قبلی نباید Hero خود را ثبت کند
            enabled: false,
            child: IgnorePointer(
              child: Opacity(
                opacity: (1 - 0.35 * w).clamp(0.0, 1.0),
                child: Transform.scale(
                  scaleX: wobble,
                  scaleY: wobble * stretch,
                  child: _outgoing,
                ),
              ),
            ),
          );
        }

        // --- ۲) انفجار: قطره‌ها + حلقه‌های شوک + برق ---
        Widget? burst;
        if (p >= _kPopAt * 0.85 && p < 0.74) {
          burst = Positioned.fill(
            child: IgnorePointer(
              child: BubblePopBurst(
                progress:
                    ((p - _kPopAt) / (0.74 - _kPopAt)).clamp(0.0, 1.0),
                direction: _dir,
              ),
            ),
          );
        }

        // --- ۳) حباب تازه: به‌سرعت باد می‌کند و فنری سرجایش می‌نشیند ---
        final inflate =
            ((p - _kInflateFrom) / (1 - _kInflateFrom)).clamp(0.0, 1.0);
        final grow = Curves.easeOutBack.transform(inflate);
        final breatheIn = 0.35 + 0.65 * grow;
        // لرزشِ فنری بعد از بادکردن (مثل ژله) که به‌سرعت آرام می‌شود
        final jellyX =
            1 + 0.085 * math.sin(inflate * math.pi * 2.6) * (1 - inflate);
        final jellyY =
            1 + 0.085 * math.sin(inflate * math.pi * 2.6 + math.pi) *
                (1 - inflate);

        final fresh = IgnorePointer(
          ignoring: inflate < 1,
          child: Opacity(
            opacity: Curves.easeOut
                .transform((inflate * 1.8).clamp(0.0, 1.0)),
            child: Transform.scale(
              scaleX: breatheIn * jellyX,
              scaleY: breatheIn * jellyY,
              child: incoming,
            ),
          ),
        );

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (old != null) old,
            if (inflate > 0) fresh,
            if (burst != null) burst,
          ],
        );
      },
    );
  }
}

/// انفجار حباب: قطره‌های گرادیانی + مه ریز + دو حلقه‌ی شوک + برق مرکز.
class BubblePopBurst extends StatelessWidget {
  const BubblePopBurst({
    super.key,
    required this.progress,
    required this.direction,
  });

  /// پیشرفت انفجار ۰..۱.
  final double progress;

  /// +۱ = بعدی، -۱ = قبلی.
  final int direction;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PopPainter(this),
      willChange: false,
    );
  }
}

class _PopPainter extends CustomPainter {
  const _PopPainter(this.w);

  final BubblePopBurst w;

  @override
  void paint(Canvas canvas, Size size) {
    if (w.progress <= 0 || w.progress >= 1) return;
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final p = w.progress;

    final ease = Curves.easeOutCubic.transform(p);
    final fade = (1 - Curves.easeIn.transform(p)).clamp(0.0, 1.0);

    // --- برق لحظه‌ی ترکیدن (فشواره‌ی مرکز) ---
    if (p < 0.45) {
      final flash = (1 - p / 0.45);
      canvas.drawCircle(
        center,
        r * (0.28 + 0.55 * ease),
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.55 * flash),
              AppColors.accentGlow.withValues(alpha: 0.28 * flash),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(center: center, radius: r * 0.9),
          ),
      );
    }

    // --- دو حلقه‌ی شوک ---
    for (var ring = 0; ring < 2; ring++) {
      final rp = ((p - ring * 0.12) / (1 - ring * 0.12)).clamp(0.0, 1.0);
      if (rp <= 0) continue;
      final rr = r * (0.25 + 0.95 * Curves.easeOutCubic.transform(rp));
      canvas.drawCircle(
        center,
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.5, r * 0.055 * (1 - rp))
          ..color = (ring == 0 ? AppColors.accentLight : Colors.white)
              .withValues(alpha: 0.45 * (1 - rp) * fade),
      );
    }

    // --- قطره‌های حباب (۱۶ عدد) ---
    const count = 16;
    for (var i = 0; i < count; i++) {
      final base = i / count * 2 * math.pi;
      final nudge = w.direction * 0.35 * math.sin(base * 2);
      final angle = base + nudge;
      final jitter = 0.82 + 0.18 * ((i * 37) % 7) / 7;
      final dist = r * (0.16 + 0.92 * ease) * jitter;
      final dx = center.dx + math.cos(angle) * dist;
      // افتِ خیلی ملایم — قطره‌ها در هوا پایین می‌روند
      final dy = center.dy +
          math.sin(angle) * dist +
          r * 0.22 * p * p;

      final dropletR =
          r * (0.055 + 0.045 * ((i * 53) % 5) / 5) * (1 - 0.45 * ease);
      if (dropletR < 0.4) continue;
      final alpha = 0.85 * fade;

      final isWhite = i.isEven;
      final rect = Rect.fromCircle(
        center: Offset(dx, dy),
        radius: dropletR,
      );
      canvas.drawCircle(
        Offset(dx, dy),
        dropletR,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.35),
            colors: isWhite
                ? [
                    Colors.white.withValues(alpha: alpha),
                    AppColors.accentLight.withValues(alpha: alpha * 0.7),
                  ]
                : [
                    AppColors.accentLight.withValues(alpha: alpha),
                    AppColors.accentDark.withValues(alpha: alpha),
                  ],
          ).createShader(rect),
      );
      // برق ریز روی قطره‌های سفید
      if (isWhite && p < 0.6) {
        canvas.drawCircle(
          Offset(dx - dropletR * 0.3, dy - dropletR * 0.34),
          dropletR * 0.3,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.8),
        );
      }
    }

    // --- مه ریز (شبنم) ---
    for (var i = 0; i < 10; i++) {
      final base = i / 10 * 2 * math.pi + 0.3;
      final dist = r * (0.30 + 1.1 * ease) * (0.85 + 0.15 * i / 10);
      final alpha = 0.35 * fade * (1 - i / 14);
      canvas.drawCircle(
        center + Offset(math.cos(base) * dist, math.sin(base) * dist * 0.9),
        r * 0.016,
        Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PopPainter oldDelegate) =>
      oldDelegate.w.progress != w.progress ||
      oldDelegate.w.direction != w.direction;
}
