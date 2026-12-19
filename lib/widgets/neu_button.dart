import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';

/// دکمه‌ی گرد نئومورفیک؛ با فشردن کمی جمع می‌شود و «فرورفته» دیده می‌شود.
///
/// [accent] = نسخه‌ی گرادیانی نارنجی برای کار اصلی (مثل پخش).
class NeuButton extends StatefulWidget {
  const NeuButton({
    super.key,
    this.onTap,
    this.icon,
    this.child,
    this.size = 52,
    this.iconSize = 22,
    this.accent = false,
    this.color,
    this.iconColor,
    this.tooltip,
  });

  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? child;
  final double size;
  final double iconSize;
  final bool accent;
  final Color? color;
  final Color? iconColor;
  final String? tooltip;

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final content = widget.child ??
        Icon(
          widget.icon,
          size: widget.iconSize,
          color: widget.iconColor ??
              (widget.accent ? Colors.white : AppColors.inkSecondary),
        );

    final button = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.size,
          height: widget.size,
          decoration: widget.accent
              ? BoxDecoration(
                  gradient: AppColors.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: _pressed ? null : AppShadows.glow(),
                )
              : BoxDecoration(
                  color: _pressed
                      ? AppColors.recessed
                      : widget.color ?? AppColors.surface,
                  shape: BoxShape.circle,
                  boxShadow: _pressed
                      ? null
                      : AppShadows.small(),
                ),
          child: Center(child: content),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
