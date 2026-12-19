import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';

/// کلید روشن/خاموش طرح مرجع:
/// خاموش = سطح فرورفته، روشن = کپسول گرادیانی + دستگیره‌ی نارنجی.
class NeuSwitch extends StatelessWidget {
  const NeuSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 62,
    this.height = 33,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final knob = height - 6;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        width: width,
        height: height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value
              ? AppColors.accent.withValues(alpha: 0.22)
              : AppColors.recessed,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          // با جهت راست‌به‌چپ خودکار جابه‌جا می‌شود
          alignment: value
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: knob,
            height: knob,
            decoration: value
                ? BoxDecoration(
                    gradient: AppColors.accentGradient,
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.glow(blur: 8, offset: 3),
                  )
                : BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.small(blur: 6, offset: 2),
                  ),
          ),
        ),
      ),
    );
  }
}
