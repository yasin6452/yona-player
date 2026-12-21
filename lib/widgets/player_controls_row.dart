import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';
import '../state/player_provider.dart' show RepeatState;

/// ردیف کنترل‌های صفحه‌ی پخش — بازطراحی‌شده:
///
///        [تصادفی]  [قبلی]  ( پخش/توقف )  [بعدی]  [تکرار]
///
///  • دکمه‌های قبلی/بعدی بزرگ‌تر و خواناترند: دایره‌ی برجسته با آیکون
///    تیره (قبلاً آیکون خاکستریِ ریز روی بدنه‌ی مذاب بود)؛
///  • همه‌ی دکمه‌ها با فشردن جمع می‌شوند و با رهاشدن فنری بالا می‌پرند
///    (elasticOut) — بازخورد لمسیِ «قطره‌ی ژله‌ای» تم؛
///  • پخش تصادفی و تکرارِ (همه‌ی آهنگ‌ها / تک‌آهنگ) کنار بقیه‌ی دکمه‌ها؛
///    حالت فعال گرادیان نارنجیِ تم می‌گیرد تا لحظه‌ای معلوم باشد روشن است.
class PlayerControlsRow extends StatelessWidget {
  const PlayerControlsRow({
    super.key,
    required this.isPlaying,
    required this.shuffleEnabled,
    required this.repeatState,
    this.onPrevious,
    this.onPlayPause,
    this.onNext,
    this.onToggleShuffle,
    this.onCycleRepeat,
  });

  final bool isPlaying;

  /// پخش تصادفی روشن است؟
  final bool shuffleEnabled;

  /// حالت تکرار فعلی: خاموش / همه‌ی آهنگ‌ها / تک‌آهنگ.
  final RepeatState repeatState;

  final VoidCallback? onPrevious;
  final VoidCallback? onPlayPause;
  final VoidCallback? onNext;
  final VoidCallback? onToggleShuffle;
  final VoidCallback? onCycleRepeat;

  @override
  Widget build(BuildContext context) {
    final repeatActive = repeatState != RepeatState.off;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Directionality(
        // مثل سیک‌بار: چینش استاندارد پخش‌کننده‌ها (قبلی سمت چپ)
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ---- پخش تصادفی ----
            _SpringyButton(
              size: 52,
              tooltip: 'پخش تصادفی',
              onTap: onToggleShuffle,
              decoration: BoxDecoration(
                color: shuffleEnabled ? null : AppColors.surface,
                gradient: shuffleEnabled ? AppColors.accentGradient : null,
                shape: BoxShape.circle,
                boxShadow: shuffleEnabled
                    ? AppShadows.glow(blur: 13)
                    : AppShadows.small(),
              ),
              child: Icon(
                Icons.shuffle_rounded,
                size: 23,
                color: shuffleEnabled ? Colors.white : AppColors.inkSecondary,
              ),
            ),
            const SizedBox(width: 10),
            // ---- آهنگ قبلی ----
            _SpringyButton(
              size: 62,
              tooltip: 'آهنگ قبلی',
              onTap: onPrevious,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: AppShadows.small(blur: 12, offset: 5),
              ),
              child: const Icon(
                Icons.skip_previous_rounded,
                size: 30,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            // ---- پخش / توقف ----
            _SpringyButton(
              size: 84,
              squash: 0.12,
              tooltip: isPlaying ? 'توقف' : 'پخش',
              onTap: onPlayPause,
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                shape: BoxShape.circle,
                boxShadow: AppShadows.glow(blur: 19, offset: 7),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 170),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey<bool>(isPlaying),
                  size: 42,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // ---- آهنگ بعدی ----
            _SpringyButton(
              size: 62,
              tooltip: 'آهنگ بعدی',
              onTap: onNext,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: AppShadows.small(blur: 12, offset: 5),
              ),
              child: const Icon(
                Icons.skip_next_rounded,
                size: 30,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 10),
            // ---- تکرار ----
            _SpringyButton(
              size: 52,
              tooltip: switch (repeatState) {
                RepeatState.off => 'تکرار (خاموش)',
                RepeatState.all => 'تکرار همه‌ی آهنگ‌ها',
                RepeatState.one => 'تکرار همین آهنگ',
              },
              onTap: onCycleRepeat,
              decoration: BoxDecoration(
                color: repeatActive ? null : AppColors.surface,
                gradient: repeatActive ? AppColors.accentGradient : null,
                shape: BoxShape.circle,
                boxShadow: repeatActive
                    ? AppShadows.glow(blur: 13)
                    : AppShadows.small(),
              ),
              child: Icon(
                repeatState == RepeatState.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                size: 23,
                color: repeatActive ? Colors.white : AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دکمه‌ی گرد با انیمیشن فشردنِ فنری:
/// فشردن ⇒ جمع‌شدن نرم (۱۱۰ms)؛ رهاکردن ⇒ برگشت فنری با اوجِ کوچکی
/// بالای اندازه‌ی اصلی (elasticOut) — قطره‌ی ژله‌ای که له و واجه می‌شود.
class _SpringyButton extends StatefulWidget {
  const _SpringyButton({
    required this.size,
    required this.decoration,
    required this.child,
    this.onTap,
    this.tooltip,
    this.squash = 0.14,
  });

  final double size;
  final Decoration decoration;
  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;

  /// میزان فرورفتگی هنگام فشردن (نسبت ۰..۱).
  final double squash;

  @override
  State<_SpringyButton> createState() => _SpringyButtonState();
}

class _SpringyButtonState extends State<_SpringyButton>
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
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, _) {
          // در برگشتِ elasticOut مقدار کنترلر لحظه‌ای منفی می‌شود
          // (حدود ۱-۰.۲۵) ⇒ اوجِ فنریِ ~۱.۰۳ بالای اندازه‌ی اصلی.
          final scale = 1 - widget.squash * _press.value;
          return Transform.scale(
            scale: scale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: widget.decoration,
              child: Center(child: widget.child),
            ),
          );
        },
      ),
    );
    final tooltip = widget.tooltip;
    if (tooltip != null) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
  }
}
