import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// کنترل‌های مذاب طرح مرجع: سه دکمه که مثل قطره‌های چسبیده
/// در یک قرص به‌هم جوش خورده‌اند (پیکانت شکل «بادام‌زمینی»).
///
/// دکمه‌ی وسط (پخش/توقف) بزرگ و گرادیانی است و دو دکمه‌ی کناری
/// (قبلی/بعدی) با یک میله‌ی نرم به آن اتصال دارند.
class PeanutControls extends StatelessWidget {
  const PeanutControls({
    super.key,
    required this.isPlaying,
    this.onPrevious,
    this.onPlayPause,
    this.onNext,
    this.compact = false,
  });

  final bool isPlaying;
  final VoidCallback? onPrevious;
  final VoidCallback? onPlayPause;
  final VoidCallback? onNext;

  /// نسخه‌ی کوچک (اگر لازم شد برای کارت‌های فشرده).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final sideR = compact ? 21.0 : 25.0;
    final bigR = compact ? 29.0 : 34.0;
    final gap = compact ? 56.0 : 62.0;
    final w = (gap + bigR) * 2 + 16;
    final h = bigR * 2 + 26;
    final c = Offset(w / 2, h / 2);

    return SizedBox(
      width: w,
      height: h,
      child: CustomPaint(
        painter: _PeanutPainter(
          center: c,
          sideRadius: sideR,
          bigRadius: bigR,
          gap: gap,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: c.dx - gap - 28,
              top: c.dy - 28,
              child: _SideIcon(
                icon: Icons.skip_previous_rounded,
                size: compact ? 48 : 56,
                iconSize: compact ? 22 : 26,
                onTap: onPrevious,
              ),
            ),
            Positioned(
              left: c.dx - 40,
              top: c.dy - 40,
              child: _CenterButton(
                isPlaying: isPlaying,
                bigRadius: bigR,
                onTap: onPlayPause,
              ),
            ),
            Positioned(
              left: c.dx + gap - 28,
              top: c.dy - 28,
              child: _SideIcon(
                icon: Icons.skip_next_rounded,
                size: compact ? 48 : 56,
                iconSize: compact ? 22 : 26,
                onTap: onNext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideIcon extends StatefulWidget {
  const _SideIcon({
    required this.icon,
    required this.size,
    required this.iconSize,
    this.onTap,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  State<_SideIcon> createState() => _SideIconState();
}

class _SideIconState extends State<_SideIcon> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.85 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: const Color(0xFF6E7378),
          ),
        ),
      ),
    );
  }
}

/// دکمه‌ی وسط (پخش/توقف): با فشردن به‌صورت ژله‌ای جمع می‌شود و
/// با رهاکردن فنری بالا می‌آید — مثل دکمه‌های صفحه‌ی «در حال پخش».
class _CenterButton extends StatefulWidget {
  const _CenterButton({
    required this.isPlaying,
    required this.bigRadius,
    this.onTap,
  });

  final bool isPlaying;
  final double bigRadius;
  final VoidCallback? onTap;

  @override
  State<_CenterButton> createState() => _CenterButtonState();
}

class _CenterButtonState extends State<_CenterButton>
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
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
    );
  }

  void _up() {
    _press.animateBack(
      0,
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, _) {
          final scale = 1 - 0.14 * _press.value;
          return Transform.scale(
            scale: scale,
            child: SizedBox(
              width: 80,
              height: 80,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: child,
                  ),
                  child: Icon(
                    widget.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    key: ValueKey<bool>(widget.isPlaying),
                    size: widget.bigRadius * 1.15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PeanutPainter extends CustomPainter {
  _PeanutPainter({
    required this.center,
    required this.sideRadius,
    required this.bigRadius,
    required this.gap,
  });

  final Offset center;
  final double sideRadius;
  final double bigRadius;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    // بدنه‌ی مذاب: دو دایره‌ی کناری + میله‌ی اتصال
    final body = Path()
      ..addOval(Rect.fromCircle(center: center.translate(-gap, 0), radius: sideRadius))
      ..addOval(Rect.fromCircle(center: center.translate(gap, 0), radius: sideRadius))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center,
            width: gap * 2 + 8,
            height: bigRadius * 0.95,
          ),
          Radius.circular(bigRadius * 0.475),
        ),
      );

    // سایه‌ی نرم پایین-راست
    canvas.save();
    canvas.translate(3, 7);
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF9CA1A6).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.restore();

    // نور بالا-چپ
    canvas.save();
    canvas.translate(-2, -4);
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();

    // بدنه‌ی سطح
    canvas.drawPath(body, Paint()..color = AppColors.surface);

    // دایره‌ی بزرگ گرادیانی (دکمه‌ی پخش)
    final big = Rect.fromCircle(center: center, radius: bigRadius);
    canvas.drawCircle(
      center,
      bigRadius,
      Paint()
        ..color = AppColors.accentGlow.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
    );
    canvas.drawCircle(
      center,
      bigRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          radius: 1.35,
          colors: [AppColors.accentLight, AppColors.accent],
        ).createShader(big),
    );
    // نقطه‌ی براق ژله‌ای
    canvas.drawCircle(
      center.translate(-bigRadius * 0.32, -bigRadius * 0.38),
      bigRadius * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _PeanutPainter oldDelegate) => false;
}
