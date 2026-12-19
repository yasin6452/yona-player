import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// اسلایدر «مایع» طرح مرجع: لوله‌ی فرورفته با سطح موج‌دار متحرک،
/// حباب‌های ریز و رگه‌ی ژله‌ای — عمودی (صدا) یا افقی (سیک).
class LiquidSlider extends StatefulWidget {
  const LiquidSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.axis = Axis.vertical,
    this.length = 220,
    this.thickness = 30,
    this.enabled = true,
  });

  /// مقدار ۰ تا ۱.
  final double value;
  final ValueChanged<double>? onChanged;

  /// وقتی دست کاربر از اسلایدر بلند می‌شود (برای سیک واقعی).
  final ValueChanged<double>? onChangeEnd;
  final Axis axis;
  final double length;
  final double thickness;
  final bool enabled;

  @override
  State<LiquidSlider> createState() => _LiquidSliderState();
}

class _LiquidSliderState extends State<LiquidSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  void _setFromPosition(Offset local, Size size) {
    if (widget.onChanged == null || !widget.enabled) return;
    final p = widget.axis == Axis.vertical
        ? 1 - (local.dy / size.height)
        : local.dx / size.width;
    final clamped = p.clamp(0.0, 1.0);
    _lastReported = clamped;
    widget.onChanged!(clamped);
  }

  double _lastReported = 0;

  @override
  void didUpdateWidget(covariant LiquidSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    // مقدار بیرونی تغییر کرده (مثلاً موقعیت پخش)؛ اگر کاربر درگ نمی‌کند
    // مقدار مرجع را دنبال می‌کنیم.
    _lastReported = widget.value.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final vertical = widget.axis == Axis.vertical;
    final value = widget.value.isFinite ? widget.value.clamp(0.0, 1.0) : 0.0;

    final child = AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        return CustomPaint(
          painter: _LiquidPainter(
            value: value,
            phase: _wave.value,
            vertical: vertical,
          ),
        );
      },
    );

    return SizedBox(
      width: vertical ? widget.thickness : widget.length,
      height: vertical ? widget.length : widget.thickness,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) {
          final box = context.findRenderObject() as RenderBox;
          _setFromPosition(box.globalToLocal(d.globalPosition), box.size);
          widget.onChangeEnd?.call(_lastReported);
        },
        onVerticalDragStart: vertical
            ? (d) => _setFromPosition(d.localPosition, _sliderSize)
            : null,
        onVerticalDragUpdate: vertical
            ? (d) => _setFromPosition(d.localPosition, _sliderSize)
            : null,
        onVerticalDragEnd: vertical
            ? (_) => widget.onChangeEnd?.call(_lastReported)
            : null,
        onHorizontalDragStart: !vertical
            ? (d) => _setFromPosition(d.localPosition, _sliderSize)
            : null,
        onHorizontalDragUpdate: !vertical
            ? (d) => _setFromPosition(d.localPosition, _sliderSize)
            : null,
        onHorizontalDragEnd: !vertical
            ? (_) => widget.onChangeEnd?.call(_lastReported)
            : null,
        child: child,
      ),
    );
  }

  Size get _sliderSize {
    final box = context.findRenderObject() as RenderBox;
    return box.size;
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({
    required this.value,
    required this.phase,
    required this.vertical,
  });

  final double value;
  final double phase;
  final bool vertical;

  static const _amp = 2.6;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (vertical ? size.width : size.height) / 2;
    final tube = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );

    // لوله‌ی فرورفته
    canvas.drawRRect(tube, Paint()..color = AppColors.recessed);

    // حاشیه‌ی داخلی ظریف
    canvas.drawRRect(
      tube.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFA9ADB2).withValues(alpha: 0.35),
    );

    if (value <= 0.004) return;

    // سطح مایع با موج سینوسی (دامنه به سمت لبه‌ها صفر می‌شود)
    final path = Path();
    const steps = 26;
    if (vertical) {
      final liquidTop = size.height * (1 - value);
      final w = size.width;
      path.moveTo(0, size.height);
      path.lineTo(0, liquidTop);
      for (var i = 1; i <= steps; i++) {
        final x = w * i / steps;
        final damp = math.sin(math.pi * x / w);
        final y = liquidTop +
            math.sin(x / (w * 0.85) + phase * math.pi * 2) * _amp * damp;
        path.lineTo(x, y);
      }
      path.lineTo(w, size.height);
      path.close();
    } else {
      final liquidRight = size.width * value;
      final h = size.height;
      path.moveTo(0, h);
      path.lineTo(0, 0);
      for (var i = 0; i <= steps; i++) {
        final y = h * i / steps;
        final damp = math.sin(math.pi * y / h);
        final x = liquidRight +
            math.sin(y / (h * 0.85) + phase * math.pi * 2) * _amp * damp;
        path.lineTo(x, y);
      }
      path.close();
    }

    // مایع داخل لوله
    canvas.save();
    canvas.clipRRect(tube);
    canvas.drawPath(
      path,
      Paint()
        ..shader = (vertical
                ? const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [AppColors.accent, AppColors.accentLight],
                  )
                : const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [AppColors.accent, AppColors.accentLight],
                  ))
            .createShader(Offset.zero & size),
    );

    if (vertical) {
      _drawBubbles(canvas, size);
      // رگه‌ی ژله‌ای براق
      final glassY = size.height * (1 - value) + 5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * 0.2, glassY, size.width * 0.28, 4.5),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.3),
      );
    }
    canvas.restore();
  }

  void _drawBubbles(Canvas canvas, Size size) {
    final fillTop = size.height * (1 - value);
    final fillHeight = size.height - fillTop;
    if (fillHeight < 12) return;
    for (var b = 0; b < 3; b++) {
      final t = (phase + b * 0.33) % 1.0;
      final y = size.height - 4 - t * (fillHeight - 8);
      final x = size.width * (0.28 + 0.44 * ((b * 41) % 10) / 10);
      if (y > fillTop + 5) {
        canvas.drawCircle(
          Offset(x, y),
          1.1 + b * 0.45,
          Paint()..color = Colors.white.withValues(alpha: 0.32),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) => true;
}
