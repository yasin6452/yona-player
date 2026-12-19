import 'package:flutter/material.dart';

import 'bubble_orbit.dart';

/// صحنه‌ی «حباب‌ترکی» تعویض آهنگ — انیمیشن خلاقانه‌ی رفتن به آهنگ بعدی/قبلی.
///
/// با تغییر [trackKey] (id آهنگ)، محتوای قبلی با کشیدنِ افقیِ جهت‌دار
/// به بیرون پرتاب می‌شود و محو می‌گردد؛ هم‌زمان دوازد حباب نارنجی از
/// مرکز می‌ترکند و محتوای جدید با چشمک فنری (easeOutBack) از سمت مخالف
/// وارد می‌شود. جهت انیمیشن با دکمه‌ی «بعدی/قبلی» هماهنگ است.
class TrackSwitchStage extends StatefulWidget {
  const TrackSwitchStage({
    super.key,
    required this.trackKey,
    required this.direction,
    required this.child,
    this.duration = const Duration(milliseconds: 620),
  });

  /// کلید ترک (id). تغییرش شروع‌کننده‌ی انیمیشن است.
  final Object trackKey;

  /// +۱ = آهنگ بعدی، -۱ = قبلی.
  final int direction;

  /// محتوای فعلی (کاور + عنوان و…) — فراخواننده آن را با داده‌ی
  /// ترکِ تازه rebuild می‌کند؛ صحنه از snapshot برای خروجی نگه می‌دارد.
  final Widget child;

  final Duration duration;

  @override
  State<TrackSwitchStage> createState() => _TrackSwitchStageState();
}

class _TrackSwitchStageState extends State<TrackSwitchStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  /// منحنی‌های اشتراکی (یک بار ساخته می‌شوند تا گوش‌دهندک اضافه نسازند).
  late final CurvedAnimation _exitSlide = CurvedAnimation(
    parent: _fx,
    curve: Curves.easeOutCubic,
  );
  late final CurvedAnimation _enterSlide = CurvedAnimation(
    parent: _fx,
    curve: const Interval(0.32, 1, curve: Curves.easeOutCubic),
  );

  /// snapshot محتوای قبلی برای انیمیشن خروج.
  Widget? _outgoing;
  Widget? _lastChild;
  int _dir = 1;

  @override
  void initState() {
    super.initState();
    _fx.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      setState(() => _outgoing = null);
    }
  }

  @override
  void didUpdateWidget(covariant TrackSwitchStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackKey != widget.trackKey && _lastChild != null) {
      _dir = widget.direction >= 0 ? 1 : -1;
      _outgoing = _lastChild;
      _fx.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fx.removeStatusListener(_onStatus);
    _exitSlide.dispose();
    _enterSlide.dispose();
    _fx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _lastChild = widget.child;

    if (_outgoing == null) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _fx,
      builder: (context, incoming) {
        final v = _fx.value;
        final dir = _dir.toDouble();

        // --- فاز خروج (کل ۶۲۰ms) ---
        final exitT = Curves.easeIn.transform(v.clamp(0.0, 1.0));
        final exit = HeroMode(
          // snapshot قبلی نباید Hero خود را ثبت کند؛ وگرنه با نسخه‌ی
          // تازه، تگِ تکراری می‌سازد.
          enabled: false,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: Offset(-0.65 * dir, 0),
            ).animate(_exitSlide),
            child: Transform.scale(
              scale: 1 + 0.30 * exitT,
              child: Opacity(
                opacity: (1 - exitT).clamp(0.0, 1.0),
                child: _outgoing,
              ),
            ),
          ),
        );

        // --- فاز ورود (از ۳۵٪ به بعد؛ چشمک فنری) ---
        final enterV = ((v - 0.32) / 0.68).clamp(0.0, 1.0);
        final enterPop = Curves.easeOutBack.transform(enterV);
        final enterSoft = Curves.easeOutCubic.transform(enterV);
        final enter = IgnorePointer(
          ignoring: enterV < 1,
          child: Transform.scale(
            scale: 0.70 + 0.30 * enterPop,
            child: Transform.rotate(
              angle: -0.10 * (1 - enterSoft) * dir,
              child: Opacity(
                opacity: Curves.easeOut.transform(enterV),
                child: incoming,
              ),
            ),
          ),
        );

        // --- لایه‌ی انفجار حباب (فقط ۵۵٪ اول) ---
        Widget? burst;
        if (v > 0.02 && v < 0.55) {
          burst = Positioned.fill(
            child: IgnorePointer(
              child: BubbleBurst(progress: v, direction: _dir),
            ),
          );
        }

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            exit,
            SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0.55 * dir, 0),
                end: Offset.zero,
              ).animate(_enterSlide),
              child: enter,
            ),
            if (burst != null) burst,
          ],
        );
      },
      child: widget.child,
    );
  }
}
