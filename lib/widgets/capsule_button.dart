import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';

/// کپسول گرادیانی نارنجی — دکمه‌ی اصلی تم (مثل «• در حال پخش» طرح مرجع).
///
/// با فشردن کمی جمع می‌شود، نرم‌تر دیده می‌شود و هاله‌ی نارنجی
/// کنارش آرام می‌گیرد؛ با رهاکردن فنری به حالت اول برمی‌گردد.
class CapsuleButton extends StatefulWidget {
  const CapsuleButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.trailing,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.fontSize = 15,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  /// عنصر انتهای کپسول (مثلاً نقطه‌ی وضعیت).
  final Widget? trailing;
  final double height;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  State<CapsuleButton> createState() => _CapsuleButtonState();
}

class _CapsuleButtonState extends State<CapsuleButton>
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
      duration: const Duration(milliseconds: 460),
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
        builder: (context, child) {
          final scale = 1 - 0.10 * _press.value;
          return Transform.scale(
            scale: scale,
            child: child,
          );
        },
        child: Container(
          height: widget.height,
          padding: widget.padding,
          decoration: BoxDecoration(
            gradient: AppColors.accentGradient,
            borderRadius: BorderRadius.circular(widget.height / 2),
            boxShadow: AppShadows.glow(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon,
                    size: widget.fontSize + 3, color: Colors.white),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 10),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// نقطه‌ی وضعیت سفید داخل کپسول (مثل «• focusing» طرح مرجع).
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, this.color = Colors.white, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.7),
            blurRadius: size,
          ),
        ],
      ),
    );
  }
}
