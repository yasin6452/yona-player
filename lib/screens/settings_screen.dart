import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../core/dark_mode.dart';
import '../core/formatters.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/blob.dart';
import '../widgets/capsule_button.dart';
import '../widgets/liquid_slider.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/progress_ring.dart';
import 'drive_screen.dart';

/// تب تنظیمات: صدا، سرعت، تایمر خواب، کتابخانه و درباره.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'تنظیمات',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 18),

            // ---- صدا و سرعت ----
            NeuCard(
              style: NeuStyle.raised,
              radius: 30,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(icon: Icons.volume_up_rounded, title: 'صدا و پخش'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      NeuButton(
                        icon: player.volume > 0
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        size: 44,
                        iconSize: 19,
                        onTap: player.toggleMute,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: LiquidSlider(
                          axis: Axis.horizontal,
                          value: player.volume,
                          onChanged: player.setVolume,
                          thickness: 26,
                          length: 240,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(player.volume * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'سرعت پخش',
                    style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in PlayerProvider.speedOptions)
                        _SpeedChip(value: s),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- تایمر خواب ----
            NeuCard(
              style: NeuStyle.raised,
              radius: 30,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(icon: Icons.nights_stay_rounded, title: 'تایمر خواب'),
                  const SizedBox(height: 6),
                  const Text(
                    'پخش بعد از زمان انتخابی آرام آرام قطع می‌شود؛ مثل قندیل که با نسیم خاموش می‌شود.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.8,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final m in PlayerProvider.sleepOptions)
                          _SleepOptionChip(minutes: m),
                      ],
                    ),
                  ),
                  if (player.sleepActive) ...[
                    const SizedBox(height: 10),
                    Text(
                      'زمان باقی‌مانده: ${_formatRemaining(player.sleepRemaining!)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- ظاهر برنامه ----
            const _ThemeModeCard(),
            const SizedBox(height: 16),

            // ---- اعلان پخش ----
            const _NotificationCard(),
            const SizedBox(height: 16),

            // ---- حالت رانندگی ----
            NeuCard(
              style: NeuStyle.raised,
              radius: 30,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(
                    icon: Icons.directions_car_rounded,
                    title: 'حالت رانندگی',
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'دکمه‌های بزرگ، کنترل با کشیدن انگشت (چپ/راست: آهنگ، بالا/پایین: صدا)، '
                    'ضربه برای پخش/توقف و حالت شب.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.8,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CapsuleButton(
                    label: 'ورود به حالت رانندگی',
                    icon: Icons.directions_car_rounded,
                    height: 46,
                    fontSize: 13.5,
                    onTap: () =>
                        Navigator.of(context).push(DriveScreen.route()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- کتابخانه ----
            NeuCard(
              style: NeuStyle.raised,
              radius: 30,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(icon: Icons.library_music_rounded, title: 'کتابخانه'),
                  const SizedBox(height: 6),
                  Text(
                    'آخرین اسکن: ${library.allTracks.isEmpty ? '—' : '${toFaDigits('${library.allTracks.length}')} آهنگ پیدا شد'}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CapsuleButton(
                    label: 'به‌روزرسانی کتابخانه',
                    icon: Icons.refresh_rounded,
                    height: 46,
                    fontSize: 13.5,
                    onTap: library.load,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- درباره ----
            NeuCard(
              style: NeuStyle.dark,
              radius: 30,
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  const SizedBox(
                    width: 86,
                    height: 86,
                    child: GradientBlob(
                      seed: 12,
                      child: Center(
                        child: Icon(
                          Icons.music_note_rounded,
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'yona Player',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'پخش‌کننده‌ی موزیک با تم «Liquid Neumorphism» — ساخته‌شده با Flutter',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.8,
                            color: AppColors.onDarkSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'طراحی و توسعه',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.onDarkSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          kDeveloperName,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentLight,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ProgressRing(
                          size: 34,
                          progress: 0.1,
                          stroke: 3,
                          showTicks: false,
                          showHand: false,
                          child: const Text(
                            '۰.۱',
                            style: TextStyle(
                              fontSize: 8.5,
                              color: AppColors.onDarkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatRemaining(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.accent),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final selected = (player.speed - value).abs() < 0.01;

    return GestureDetector(
      onTap: () => player.setSpeed(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.accentGradient : null,
          color: selected ? null : AppColors.recessed,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Text(
          '$value×',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}

class _SleepOptionChip extends StatelessWidget {
  const _SleepOptionChip({required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final selected =
        player.sleepActive && player.sleepSettingMinutes == minutes;

    return GestureDetector(
      onTap: () => player.startSleepTimer(minutes),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.accentGradient : null,
          color: selected ? null : AppColors.recessed,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Text(
          '$minutes دقیقه',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}


// ======================================================================
// ظاهر برنامه: سیستم / روشن / تیره
// ======================================================================

class _ThemeModeCard extends StatelessWidget {
  const _ThemeModeCard();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DarkModeController>();

    const labels = <AppThemeMode, String>{
      AppThemeMode.system: 'مطابق سیستم',
      AppThemeMode.light: 'روشن',
      AppThemeMode.dark: 'تیره',
    };

    return NeuCard(
      style: NeuStyle.raised,
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.dark_mode_rounded,
            title: 'ظاهر برنامه',
          ),
          const SizedBox(height: 6),
          const Text(
            'حالت «مطابق سیستم» با تنظیم دارک‌مود گوشی هماهنگ می‌شود.',
            style: TextStyle(
              fontSize: 12,
              height: 1.8,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in AppThemeMode.values)
                GestureDetector(
                  onTap: () => controller.setMode(m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: controller.mode == m
                          ? AppColors.accentGradient
                          : null,
                      color: controller.mode == m ? null : AppColors.recessed,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(
                      labels[m]!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: controller.mode == m
                            ? Colors.white
                            : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// وضعیت اعلان پخش (نوار اعلان گوشی)
// ======================================================================

class _NotificationCard extends StatefulWidget {
  const _NotificationCard();

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with WidgetsBindingObserver {
  PermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // بعد از برگشتن از تنظیمات گوشی وضعیت را دوباره بخوان
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final s = await Permission.notification.status;
      if (mounted) setState(() => _status = s);
    } catch (_) {}
  }

  Future<void> _enable() async {
    try {
      var s = await Permission.notification.request();
      if (!s.isGranted) {
        // قبلاً رد شده؛ فقط از تنظیمات گوشی می‌شود روشنش کرد
        await openAppSettings();
        s = await Permission.notification.status;
      }
      if (mounted) setState(() => _status = s);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final granted = _status?.isGranted ?? false;

    return NeuCard(
      style: NeuStyle.raised,
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.notifications_active_rounded,
            title: 'اعلان پخش',
          ),
          const SizedBox(height: 6),
          Text(
            granted
                ? 'اعلان فعال است؛ هنگام پخش، آهنگ و دکمه‌های کنترل در نوار اعلان گوشی دیده می‌شود.'
                : 'اعلان خاموش است؛ برای دیدن آهنگ در حال پخش و دکمه‌های کنترل در نوار اعلان، آن را روشن کنید. '
                    'روی گوشی‌های شیائومی: تنظیمات ← اعلان‌ها ← yona Player.',
            style: const TextStyle(
              fontSize: 12,
              height: 1.8,
              color: AppColors.inkSecondary,
            ),
          ),
          if (!granted) ...[
            const SizedBox(height: 14),
            CapsuleButton(
              label: 'روشن کردن اعلان',
              icon: Icons.notifications_rounded,
              height: 46,
              fontSize: 13.5,
              onTap: _enable,
            ),
          ],
        ],
      ),
    );
  }
}
