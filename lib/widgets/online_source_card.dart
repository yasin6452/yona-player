import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../widgets/pressable.dart';

/// کارت یک سرویس آنلاین (ملودی فای / سانگ‌سرا) در صفحه‌ی خانه.
///
/// طرح افقی جمع‌وجور: حباب آیکنِ رنگِ سازمانی سرویس + نام + توضیح
/// یک‌خطی — تا صفحه‌ی خانه بدون اسکرول جا شود. با لمس، مثل بقیه‌ی
/// عناصر تم، ژله‌ای جمع می‌شود.
class OnlineSourceCard extends StatelessWidget {
  const OnlineSourceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.signedIn,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  /// رنگ سازمانی سرویس (بنفش ملودی فای / فیروزه‌ای سانگ‌سرا).
  final Color color;
  final VoidCallback onTap;

  /// null = نشان داده نمی‌شود؛ true/false = نقطه‌ی وضعیت ورود.
  final bool? signedIn;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      squash: 0.1,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFA9ADB2).withValues(alpha: 0.35),
              offset: const Offset(4, 4),
              blurRadius: 10,
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.85),
              offset: const Offset(-4, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.72)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.38),
                    blurRadius: 10,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (signedIn != null) ...[
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: signedIn! ? color : AppColors.inkSecondary,
                  boxShadow: signedIn!
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.6),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
