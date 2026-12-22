import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';
import '../core/dark_mode.dart';

/// سبک‌های سطح در تم نئومورفیک.
enum NeuStyle {
  /// برجسته (کارت معمولی).
  raised,

  /// فرورفته (شیار، اسلایدر، جعبه‌ی جستجو).
  recessed,

  /// صاف بدون سایه.
  flat,

  /// کارت تیره‌ی آلبوم.
  dark,
}

/// ظرف پایه‌ی همه‌ی سطح‌های تم.
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.style = NeuStyle.raised,
    this.radius = 28,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.width,
    this.height,
    this.alignment,
    this.margin,
  });

  final Widget child;
  final NeuStyle style;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final Widget card = switch (style) {
      NeuStyle.raised => Container(
          width: width,
          height: height,
          alignment: alignment,
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? AppColors.surface,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: AppShadows.raised(),
          ),
          child: child,
        ),
      NeuStyle.recessed => CustomPaint(
          painter: _InsetShadowPainter(radius: radius),
          child: Container(
            width: width,
            height: height,
            alignment: alignment,
            padding: padding,
            decoration: BoxDecoration(
              color: color ?? AppColors.recessed,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: child,
          ),
        ),
      NeuStyle.flat => Container(
          width: width,
          height: height,
          alignment: alignment,
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? AppColors.surface,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: child,
        ),
      NeuStyle.dark => Builder(
          builder: (context) {
            final scope = DarkScope.maybeOf(context);
            final pre = scope?.preTransform;
            if (scope != null && scope.dark && pre != null) {
              // برنامه تیره است و فیلتر سراسری (تیرگی/پوسته) رنگ‌ها را تغییر
              // می‌دهد؛ پس رنگ کارت را «پیش‌تبدیل» می‌کنیم تا بعد از فیلتر
              // همان زغالی بماند، و محتوای داخلش را از فیلتر خارج می‌کنیم.
              return Container(
                width: width,
                height: height,
                alignment: alignment,
                padding: padding,
                decoration: BoxDecoration(
                  color: pre(color ?? AppColors.charcoal),
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.55),
                      offset: const Offset(6, 8),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: UndoDark(child: child),
              );
            }
            return Container(
              width: width,
              height: height,
              alignment: alignment,
              padding: padding,
              decoration: BoxDecoration(
                color: color ?? AppColors.charcoal,
                borderRadius: BorderRadius.circular(radius),
                boxShadow: AppShadows.dark(),
              ),
              child: child,
            );
          },
        ),
    };

    if (margin != null) {
      return Padding(padding: margin!, child: card);
    }
    return card;
  }
}

/// سایه‌ی داخلی (فرورفتگی) — چون BoxShadow اینست‌سایه ندارد، دستی می‌کشیم:
/// استروکِ هم‌شکل را کمی جابه‌جا می‌زنیم و فقط بخش داخل کلیپ دیده می‌شود.
class _InsetShadowPainter extends CustomPainter {
  _InsetShadowPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius.clamp(0, size.shortestSide / 2)),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

    // سایه‌ی تیره از لبه‌ی بالا-چپ به داخل
    canvas.save();
    canvas.clipPath(Path()..addRRect(rrect));
    canvas.translate(5, 5);
    paint.color = const Color(0xFFA9ADB2).withValues(alpha: 0.55);
    canvas.drawRRect(rrect, paint);
    canvas.restore();

    // نور از لبه‌ی پایین-راست به داخل
    canvas.save();
    canvas.clipPath(Path()..addRRect(rrect));
    canvas.translate(-5, -5);
    paint.color = Colors.white.withValues(alpha: 0.85);
    canvas.drawRRect(rrect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InsetShadowPainter oldDelegate) =>
      oldDelegate.radius != radius;
}
