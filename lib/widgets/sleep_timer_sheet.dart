import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../state/player_provider.dart';
import 'capsule_button.dart';
import 'neu_card.dart';

/// شیت «تایمر خواب» — گزینه‌های آماده + زمان دلخواه (دقیقه یا ساعت،
/// هر چه کاربر خودش تعیین کند).
///
/// ورودی همه‌ی جاها (کارت خانه، دکمه‌ی صفحه‌ی پخش، تنظیمات) به همین
/// شیت ختم می‌شود تا کاربر کنترل کامل روی مدت داشته باشد.
Future<void> showSleepTimerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => const _SleepTimerSheet(),
  );
}

class _SleepTimerSheet extends StatefulWidget {
  const _SleepTimerSheet();

  @override
  State<_SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends State<_SleepTimerSheet> {
  final TextEditingController _custom = TextEditingController();

  /// واحد ورودیِ دلخواه: false = دقیقه، true = ساعت.
  bool _hours = false;

  /// سقف مجاز تایمر: ۲۴ ساعت.
  static const int _kMaxMinutes = 1440;

  static const List<int> _quickMinutes = <int>[15, 30, 45, 60, 120];

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  String _quickLabel(int minutes) => minutes < 60
      ? '${toFaDigits('$minutes')} دقیقه'
      : '${toFaDigits('${minutes ~/ 60}')} ساعت';

  String _humanMinutes(int minutes) => minutes < 60
      ? '${toFaDigits('$minutes')} دقیقه'
      : (minutes % 60 == 0
          ? '${toFaDigits('${minutes ~/ 60}')} ساعت'
          : '${toFaDigits('${minutes ~/ 60}')} ساعت و ${toFaDigits('${minutes % 60}')} دقیقه');

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.charcoal,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  void _start(PlayerProvider player, int minutes) {
    player.startSleepTimer(minutes);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('تایمر خواب روشن شد: ${_humanMinutes(minutes)}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.charcoal,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  void _startCustom(PlayerProvider player) {
    final raw = toEnDigits(_custom.text).trim();
    final value = int.tryParse(raw);
    if (value == null || value <= 0) {
      _toast('یک عدد وارد کنید؛ مثلاً ۲۵');
      return;
    }
    final minutes = _hours ? value * 60 : value;
    if (minutes < 1 || minutes > _kMaxMinutes) {
      _toast('بازه‌ی مجاز: از ۱ دقیقه تا ۲۴ ساعت');
      return;
    }
    _start(player, minutes);
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final remaining = player.sleepRemaining;
    final active = remaining != null;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(14),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 34,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // دستگیره‌ی شیت
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(top: 4, bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.recessed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Text(
                  'تایمر خواب',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'پخش بعد از زمان انتخابی به‌آرامی قطع می‌شود؛ مدت را خودتان '
                  'تعیین کنید — دقیقه یا ساعت.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.8,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                // ---- وضعیت فعلی + خاموش‌کردن ----
                if (active) ...[
                  NeuCard(
                    style: NeuStyle.recessed,
                    radius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.nights_stay_rounded,
                          size: 22,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'زمان باقی‌مانده',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                              Text(
                                toFaDigits(formatDurationLong(remaining!)),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  CapsuleButton(
                    label: 'خاموش کردن تایمر',
                    icon: Icons.close_rounded,
                    height: 44,
                    fontSize: 13.5,
                    onTap: () {
                      player.stopSleepTimer();
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.of(context).pop();
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: const Text('تایمر خواب خاموش شد'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.charcoal,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            duration:
                                const Duration(milliseconds: 1600),
                          ),
                        );
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // ---- گزینه‌های آماده ----
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in _quickMinutes)
                      _SleepChip(
                        label: _quickLabel(m),
                        selected: active &&
                            player.sleepSettingMinutes == m,
                        onTap: () => _start(player, m),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // ---- زمان دلخواه ----
                const Text(
                  'زمان دلخواه',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: NeuCard(
                        style: NeuStyle.recessed,
                        radius: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _custom,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9۰-۹]'),
                            ),
                          ],
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(vertical: 12),
                            hintText: 'مثلاً ۲۵',
                            hintStyle: TextStyle(
                              color: AppColors.inkSecondary,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _UnitChip(
                      label: 'دقیقه',
                      selected: !_hours,
                      onTap: () => setState(() => _hours = false),
                    ),
                    const SizedBox(width: 6),
                    _UnitChip(
                      label: 'ساعت',
                      selected: _hours,
                      onTap: () => setState(() => _hours = true),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CapsuleButton(
                  label: 'شروع تایمر',
                  icon: Icons.timer_rounded,
                  height: 48,
                  fontSize: 14.5,
                  onTap: () => _startCustom(player),
                ),
                const SizedBox(height: 8),
                const Text(
                  'بازه‌ی مجاز: از ۱ دقیقه تا ۲۴ ساعت',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// چیپ گزینه‌ی آماده — با انیمیشن فشردن مثل بقیه‌ی دکمه‌های تم.
class _SleepChip extends StatefulWidget {
  const _SleepChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SleepChip> createState() => _SleepChipState();
}

class _SleepChipState extends State<_SleepChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            gradient: widget.selected ? AppColors.accentGradient : null,
            color: widget.selected ? null : AppColors.recessed,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: widget.selected ? Colors.white : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// چیپ انتخاب واحد (دقیقه / ساعت).
class _UnitChip extends StatefulWidget {
  const _UnitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_UnitChip> createState() => _UnitChipState();
}

class _UnitChipState extends State<_UnitChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: widget.selected ? AppColors.accentGradient : null,
            color: widget.selected ? null : AppColors.recessed,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: widget.selected ? Colors.white : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
