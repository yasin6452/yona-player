import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';

/// کپسول گرادیانی نارنجی — دکمه‌ی اصلی تم (مثل «• در حال پخش» طرح مرجع).
class CapsuleButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: AppShadows.glow(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: fontSize + 3, color: Colors.white),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
          ],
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
