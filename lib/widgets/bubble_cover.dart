import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../models/track.dart';
import 'track_artwork.dart';

/// کاور به‌شکل «حباب صابون» — خودِ کار، خودِ حباب است.
///
/// لایه‌ها (از پشت به جلو):
///  ۱) هاله‌ی نارنجیِ ضربان‌دار پشت حباب
///  ۲) کاور دایره‌ای که آرام داخل حباب می‌چرخد (تصویر می‌چرخد، نه غشا —
///     حس فیزیکی حباب واقعی)
///  ۳) غشای حباب [BubbleMembrane]: لبه‌ی روشن، برق هلالی بالا-چپ،
///     انعکاس نارنجیِ تم در پایین و موج نور چرخان روی لبه (هنگام پخش)
///  ۴) [BubbleInkRing]: خط نازک نامظم دور کاور — به‌جای قطره‌های
///     مداری قدیمی؛ داخل همان تبدیلِ مقیاس رسم می‌شود، پس دقیقاً
///     همراه خودِ حباب با ضربان پخش تپش می‌کند.
///
/// ضربان: هنگام پخش هر ~۶۲۰ms یک «تپش دوتایی» (مثل قلب: توپ…توپ) با
/// تغییر اندازه — همراه با موزیک نفس می‌کشد؛ در توقف، تنفس آرام ۲.۴s تم.
class BubbleCover extends StatefulWidget {
  const BubbleCover({
    super.key,
    required this.track,
    required this.playing,
    this.size = 168,
    this.glow = true,
    this.ring = false,
    this.rotate = true,
  });

  final Track track;

  /// آیا آهنگ در حال پخش است؟
  final bool playing;

  final double size;

  /// هاله‌ی نارنجی نبض‌دار پشت حباب.
  final bool glow;

  /// خط نازک نامظم دور کاور (فقط صفحه‌ی پخش).
  final bool ring;

  /// چرخش آرام تصویر داخل حباب.
  final bool rotate;

  @override
  State<BubbleCover> createState() => _BubbleCoverState();
}

class _BubbleCoverState extends State<BubbleCover>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );
  late final AnimationController _beat = AnimationController(vsync: this);
  late final AnimationController _sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6500),
  );

  /// جابه‌جایی آرام شکلِ خطِ نامظم دور کاور.
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant BubbleCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _sync();
  }

  @override
  void dispose() {
    _spin.dispose();
    _beat.dispose();
    _sheen.dispose();
    _drift.dispose();
    super.dispose();
  }

  void _sync() {
    // خط نامظم همیشه آرام شکل عوض می‌کند — چه در پخش، چه در توقف
    if (widget.ring) {
      _drift.repeat();
    } else {
      _drift.stop();
    }
    if (widget.playing) {
      if (widget.rotate) _spin.repeat();
      _beat
        ..duration = const Duration(milliseconds: 620)
        ..repeat();
      _sheen.repeat();
    } else {
      _spin.stop(); // زاویه‌ی فعلی حفظ می‌شود
      _sheen.stop();
      _beat
        ..duration = const Duration(milliseconds: 2400)
        ..repeat(reverse: true);
    }
  }

  /// پوش ضربان ۰..۱ — تپش دوتاییِ قلب‌مانند (توپ…توپ) هنگام پخش.
  double get _beatEnvelope {
    final t = _beat.value;
    if (!widget.playing) return 0;
    double b1 = 0;
    double b2 = 0;
    if (t < 0.30) b1 = math.sin(math.pi * t / 0.30);
    if (t >= 0.42 && t < 0.70) {
      b2 = 0.55 * math.sin(math.pi * (t - 0.42) / 0.28);
    }
    return math.max(b1, b2);
  }

  /// تنفس آرام ۰..۱ در حالت توقف.
  double get _breathe {
    if (widget.playing) return 0;
    return Curves.easeInOut.transform(_beat.value);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _spin,
        _beat,
        _sheen,
        _drift,
      ]),
      // خود کاور هر فریم بازساخته نمی‌شود؛ فقط غشا و تبدیل‌ها رسم می‌شوند
      child: TrackArtwork(track: widget.track, size: size, circular: true),
      builder: (context, artwork) {
        final beat = _beatEnvelope;
        final breathe = _breathe;
        final scale = 1 + (widget.playing ? 0.05 * beat : 0.028 * breathe);
        // شنا و لرزش خیلی ملایم — حباب «زنده» است
        final bob =
            math.sin(_sheen.value * 2 * math.pi) * size * 0.011;
        final sway =
            math.sin(_sheen.value * 2 * math.pi + 0.7) * 0.012;

        final bubble = Transform.translate(
          offset: Offset(0, widget.playing ? bob : 0),
          child: Transform.rotate(
            angle: widget.playing ? sway : 0,
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // تصویر داخل حباب — چرخش تصویر، غشا ثابت می‌ماند
                    Transform.rotate(
                      angle: _spin.value * 2 * math.pi,
                      child: artwork,
                    ),
                    // غشای حباب روی تصویر
                    Positioned.fill(
                      child: CustomPaint(
                        painter: BubbleMembrane(
                          beat: beat,
                          breathe: breathe,
                          sheen: _sheen.value,
                          playing: widget.playing,
                        ),
                      ),
                    ),
                    // خط نازک نامظم دور کاور — داخل همان تبدیلِ مقیاس،
                    // پس دقیقاً همراه خودِ حباب با ضربان باد می‌کند
                    if (widget.ring)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: BubbleInkRing(
                            pulse: math.max(beat, breathe),
                            t: _drift.value,
                            seed: widget.track.id % 997 + 5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (widget.glow)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1 + 0.05 * beat + 0.06 * breathe,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(
                              alpha: widget.playing
                                  ? 0.15 + 0.22 * beat
                                  : 0.09 + 0.09 * breathe,
                            ),
                            blurRadius: size * 0.30,
                            spreadRadius: size * 0.02,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              bubble,
            ],
          ),
        );
      },
    );
  }
}

/// غشای حباب صابون — روی کاور دایره‌ای می‌نشیند:
///
///  ۱) انعکاس محیطی نارنجی در پایین حباب (نور اتاقِ تم)
///  ۲) حلقه‌ی لبه: بالای حباب روشن، پایین مات (مثل غشای واقعی)
///  ۳) برق هلالی بزرگ بالا-چپ + نقطه‌ی برق ریز (براقیت ژله‌ای)
///  ۴) موج نور چرخان روی لبه هنگام پخش — رنگین‌کمانیِ نارنجی/سفید
class BubbleMembrane extends CustomPainter {
  const BubbleMembrane({
    required this.beat,
    required this.breathe,
    required this.sheen,
    required this.playing,
  });

  /// پوش ضربان پخش ۰..۱.
  final double beat;

  /// تنفس آرام ۰..۱ (توقف).
  final double breathe;

  /// فاز موج نور ۰..۱.
  final double sheen;

  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final glow = math.max(beat, breathe); // شدت کلی ۰..۱

    // ۱) انعکاس محیطی پایین
    canvas.drawCircle(
      center.translate(0, r * 0.52),
      r * 0.85,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.7),
          radius: 1.05,
          colors: [
            Color(0x59FF7A45), // نارنجی تم
            Color(0x12FFB490),
            Color(0x00FF9A6B),
          ],
        ).createShader(
          Rect.fromCircle(
            center: center.translate(0, r * 0.52),
            radius: r * 0.85,
          ),
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );

    // ۲) حلقه‌ی لبه‌ی غشا
    final rimRect = Rect.fromCircle(center: center, radius: r - r * 0.02);
    canvas.drawCircle(
      center,
      r - r * 0.015,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, r * 0.022)
        ..shader = SweepGradient(
          center: Alignment.center,
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: const [
            Color(0x5FFFFFFF),
            Color(0xB4FFFFFF), // بالا: برق غشا
            Color(0x5FFFFFFF),
            Color(0x2EFFB490), // پایین: ته‌رنگ نارنجی
            Color(0x5FFFFFFF),
          ],
          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
          transform: const GradientRotation(-1.5707963), // قله بالا
        ).createShader(rimRect),
    );

    // ۳) برق هلالی بزرگ بالا-چپ (با ضربان کمی جان می‌گیرد)
    canvas.drawArc(
      rimRect,
      math.pi * 1.06,
      math.pi * 0.44,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.085 * (1 + 0.15 * glow)
        ..color = Colors.white.withValues(alpha: 0.20 + 0.15 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    // نقطه‌ی برق کوچک مقابل (پایین-راست) — تعادل نوری
    canvas.drawCircle(
      center.translate(r * 0.52, r * 0.42),
      r * 0.035,
      Paint()..color = Colors.white.withValues(alpha: 0.20 + 0.16 * glow),
    );
    // نقطه‌ی برق اصلی بالا-چپ
    canvas.drawCircle(
      center.translate(-r * 0.46, -r * 0.52),
      r * 0.05,
      Paint()..color = Colors.white.withValues(alpha: 0.30 + 0.22 * glow),
    );

    // ۴) موج نور چرخان روی لبه — فقط هنگام پخش
    if (playing) {
      final sweepStart = sheen * 2 * math.pi;
      canvas.drawArc(
        rimRect,
        sweepStart,
        math.pi * 0.34,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.05
          ..color = const Color(0xFFFFB490).withValues(alpha: 0.30),
      );
      // موج دوم، کوچک‌تر و سست‌تر (نورِ دومِ رنگین‌کمانی)
      canvas.drawArc(
        rimRect,
        sweepStart + math.pi * 0.62,
        math.pi * 0.20,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.038
          ..color = Colors.white.withValues(alpha: 0.22),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BubbleMembrane old) =>
      old.beat != beat ||
      old.breathe != breathe ||
      old.sheen != sheen ||
      old.playing != playing;
}

/// خط نازکِ نامظم دور کاور — به‌جای قطره‌های مداریِ قدیمی.
///
/// شکل خط از جمعِ سه هارمونیک سینوسی با فرکانس‌های عدد صحیح ساخته
/// می‌شود (فرکانس صحیح ⇒ حلقه بی‌درز بسته می‌شود) و دامنه/فازِ آنها
/// از seed آهنگ مشتق می‌شود — هر آهنگ خطِ مخصوص خودش را دارد و با
/// تعویض آهنگ شکل تازه می‌گیرد. موج آرام [t] خط را دائماً می‌گرداند
/// و [pulse] (ضربان پخش یا تنفس توقف) شفافیت و ضخامت را نفس می‌کشد.
/// خط داخل همان تبدیلِ مقیاسِ حباب رسم می‌شود، پس دقیقاً همراه خود
/// حباب تپش می‌کند؛ مجموع دامنه‌ی ناهمواری‌ها ~۴٪ است تا در اوج ضربان
/// هم به حلقه‌ی پیشرفتِ دور برخورد نکند.
class BubbleInkRing extends CustomPainter {
  const BubbleInkRing({
    required this.pulse,
    required this.t,
    required this.seed,
  });

  /// شدت ضربان/تنفس ۰..۱.
  final double pulse;

  /// فاز موج ۰..۱.
  final double t;

  /// seed مخصوص آهنگ (شکل در طول یک آهنگ ثابت می‌ماند).
  final int seed;

  /// عدد شبه‌تصادفیِ قطعی -۱..۱.
  double _rand(int i) {
    final x = math.sin(seed * 12.9898 + i * 78.233) * 43758.5453;
    return x - x.roundToDouble();
  }

  /// ناهمواری شعاع در زاویه‌ی [a] (نسبت به شعاع پایه).
  double _wobble(double a) {
    final phase = t * 2 * math.pi;
    final h1 = 0.012 + 0.010 * (0.5 + 0.5 * _rand(1));
    final h2 = 0.007 + 0.007 * (0.5 + 0.5 * _rand(2));
    final h3 = 0.003 + 0.004 * (0.5 + 0.5 * _rand(3));
    return h1 * math.sin(3 * a + phase + 2 * _rand(4)) +
        h2 * math.sin(6 * a - 1.4 * phase + 3 * _rand(5)) +
        h3 * math.sin(11 * a + 0.7 * phase + 4 * _rand(6));
  }

  Path _buildPath(Size size, {double extra = 0, double twist = 0}) {
    final c = Offset(size.width / 2, size.height / 2);
    final base = size.shortestSide / 2;
    final path = Path();
    const steps = 128;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * 2 * math.pi;
      final r = base * (1 + extra + _wobble(a + twist));
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildPath(size);

    // هاله‌ی نارنجی نرم زیر خط — با ضربان جان می‌گیرد
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(4.0, size.shortestSide * 0.045)
        ..color = AppColors.accentGlow.withValues(alpha: 0.05 + 0.16 * pulse)
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, size.shortestSide * 0.03),
    );

    // خودِ خط نازک — سفید مرواریدی، با ضربان کمی ضخیم‌تر/شفاف‌تر
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth =
            math.max(1.1, size.shortestSide * 0.008) * (1 + 0.45 * pulse)
        ..color = Colors.white.withValues(alpha: 0.30 + 0.32 * pulse),
    );

    // پژواکِ محوتر و چرخیده — حسِ دو بار «با دست» دور زدن قلم
    canvas.drawPath(
      _buildPath(size, extra: 0.008, twist: 0.35),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = math.max(0.8, size.shortestSide * 0.004)
        ..color = Colors.white.withValues(alpha: 0.10 + 0.14 * pulse),
    );
  }

  @override
  bool shouldRepaint(covariant BubbleInkRing old) =>
      old.pulse != pulse || old.t != t || old.seed != seed;
}
