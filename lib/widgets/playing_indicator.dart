import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// اکولایزر ۴میله‌ای «مایع» — نشان آهنگ در حال پخش.
///
/// میله‌ها با فازهای پلکانی بالا و پایین می‌روند (مثل موج) و رنگشان
/// گرادیان نارنجی تم است. با توقف پخش، میله‌ها نرم پایین می‌آیند و
/// «خاموش» می‌مانند — یعنی همان ردیف، حتی وقتی pause است، به‌عنوان
/// آهنگِ جاری قابل تشخیص می‌ماند.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({
    super.key,
    this.size = 20,
    this.barCount = 4,
    this.playing = true,
    this.color,
    this.dimmed = false,
  });

  /// ارتفاع کل (پهنای هر میله size*0.22).
  final double size;

  final int barCount;

  /// آیا پخش جریان دارد؟
  final bool playing;

  /// رنگ میله‌ها؛ پیش‌فرض گرادیان نارنجی تم.
  final Color? color;

  /// نسخه‌ی کم‌نور (روی پرده‌ی تیره‌ی ردیف جاری).
  final bool dimmed;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) {
      _wave.repeat();
    } else {
      _wave.value = 0.62; // نمایه‌ی ساکنِ «pause»
    }
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing == oldWidget.playing) return;
    if (widget.playing) {
      _wave.repeat();
    } else {
      // نرم فرود بیاید، نه قطعِ ناگهانی
      _wave.animateTo(
        0.62,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.size;
    final barW = (w * 0.22).clamp(1.6, 5.0);

    return AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        final t = _wave.value;
        // دقیقاً یکی از رنگ/گرادیان مقدار می‌گیرد (محدودیت ShapeDecoration)
        final Color? barColor = widget.color ??
            (widget.dimmed
                ? Colors.white.withValues(alpha: 0.85)
                : null);
        final Gradient? barGradient =
            (widget.color == null && !widget.dimmed)
                ? const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [AppColors.accent, AppColors.accentLight],
                  )
                : null;
        return SizedBox(
          width: barW * widget.barCount + barW * (widget.barCount - 1),
          height: w,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(widget.barCount, (i) {
              // فاز پلکانی: هر میله کمی دیرتر/زودتر از قبلی می‌رقصد
              final phase = t * 2 * math.pi + i * 0.55;
              final hop = (math.sin(phase) + 1) / 2; // 0..1
              // نمایه‌ی ساکن: میله‌ها به‌ترتیب کوتاه/بلند
              final rest = 0.28 + 0.42 * (i % widget.barCount) / 2;
              final h = widget.playing
                  ? (0.22 + 0.78 * Curves.easeInOutCubic.transform(hop)) * w
                  : rest * w;
              return Padding(
                padding: EdgeInsetsDirectional.only(
                  end: i == widget.barCount - 1 ? 0 : barW,
                ),
                child: Container(
                  width: barW,
                  height: h.clamp(2.0, w),
                  decoration: ShapeDecoration(
                    color: barColor,
                    gradient: barGradient,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
