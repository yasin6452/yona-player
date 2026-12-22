import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/dark_mode.dart';
import '../core/formatters.dart';
import '../services/native_service.dart';
import '../services/tag_editor_service.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/blob.dart';
import '../widgets/capsule_button.dart';
import '../widgets/liquid_slider.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sleep_timer_sheet.dart';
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in PlayerProvider.sleepOptions)
                        _SleepOptionChip(minutes: m),
                      // زمان دلخواه: دقیقه یا ساعت — هرچه کاربر بگوید
                      const _SleepOptionChip.custom(),
                    ],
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

            // ---- ظاهر برنامه (پوسته + حالت روشن/تیره) ----
            const _ThemeModeCard(),
            const SizedBox(height: 16),

            // ---- اعلان، پس‌زمینه و جزیره‌ی پویا ----
            const _PlaybackHealthCard(),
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
              child: Builder(
                builder: (context) {
                  final theming = context.watch<DarkModeController>();
                  return Row(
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
                            Text(
                              'پخش‌کننده‌ی موزیک با تم «${theming.skin == AppSkin.aurora ? 'Aurora' : 'Liquid Neumorphism'}» — ساخته‌شده با Flutter',
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.8,
                                color: AppColors.onDarkSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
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
                  );
                },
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

    return _PressChip(
      selected: selected,
      label: '$value×',
      onTap: () => player.setSpeed(value),
    );
  }
}

class _SleepOptionChip extends StatelessWidget {
  const _SleepOptionChip({required this.minutes}) : custom = false;

  /// چیپ «دلخواه…» — شیت تایمر خواب با زمان دلخواه را باز می‌کند.
  const _SleepOptionChip.custom()
      : minutes = 0,
        custom = true;

  final int minutes;
  final bool custom;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    if (custom) {
      final isCustom = player.sleepActive &&
          !PlayerProvider.sleepOptions.contains(player.sleepSettingMinutes);
      return _PressChip(
        selected: isCustom,
        label: 'دلخواه…',
        onTap: () => showSleepTimerSheet(context),
      );
    }

    return _PressChip(
      selected: player.sleepActive && player.sleepSettingMinutes == minutes,
      label: minutes < 60 ? '$minutes دقیقه' : '${minutes ~/ 60} ساعت',
      onTap: () => player.startSleepTimer(minutes),
    );
  }
}

/// چیپ لمسی مشترک — چیپ‌های تم با فشردن نرم جمع می‌شوند تا مثل
/// بقیه‌ی دکمه‌های تم بازخورد لمسی بدهند.
class _PressChip extends StatefulWidget {
  const _PressChip({
    required this.selected,
    required this.label,
    required this.onTap,
    this.leading,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  /// نقطه/آیکن کوچک قبل از متن (مثلاً پیش‌نمایش رنگ پوسته).
  final Widget? leading;

  @override
  State<_PressChip> createState() => _PressChipState();
}

class _PressChipState extends State<_PressChip> {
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 7),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      widget.selected ? Colors.white : AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ======================================================================
// ظاهر برنامه: پوسته (Liquid / Aurora) + حالت سیستم / روشن / تیره
// ======================================================================

class _ThemeModeCard extends StatelessWidget {
  const _ThemeModeCard();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DarkModeController>();

    const modeLabels = <AppThemeMode, String>{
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
            icon: Icons.palette_rounded,
            title: 'ظاهر برنامه',
          ),
          const SizedBox(height: 6),
          const Text(
            'پوسته‌ی ظاهری را انتخاب کنید — هر دو پوسته حالت روشن و تیره دارند. '
            'پیش‌فرض همان Liquid فعلی است؛ Aurora از طرح SONA پیروی می‌کند: در '
            'حالت روشن زمینه‌ی یخی-نیلی و در حالت تیره مشکی-بنفش با اکسنت نیلی.',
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
              for (final s in AppSkin.values)
                _SkinChip(
                  skin: s,
                  selected: controller.skin == s,
                  onTap: () => controller.setSkin(s),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'حالت رنگ',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in AppThemeMode.values)
                _PressChip(
                  selected: controller.mode == m,
                  label: modeLabels[m]!,
                  onTap: () => controller.setMode(m),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'حالت «مطابق سیستم» با تنظیم دارک‌مود گوشی هماهنگ می‌شود.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.8,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// چیپ انتخاب پوسته — با نقطه‌ی پیش‌نمایش رنگ واقعی (KeepHue می‌کارد
/// که رنگ نقطه در هر پوسته/حالتی همان بماند که هست).
class _SkinChip extends StatelessWidget {
  const _SkinChip({
    required this.skin,
    required this.selected,
    required this.onTap,
  });

  final AppSkin skin;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAurora = skin == AppSkin.aurora;
    return _PressChip(
      selected: selected,
      label: isAurora ? 'Aurora — نیلی' : 'Liquid — نارنجی',
      onTap: onTap,
      leading: KeepHue(
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            gradient: isAurora
                ? const LinearGradient(
                    colors: [Color(0xFF98A7FF), Color(0xFF5166F7)],
                  )
                : AppColors.accentGradient,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// اعلان پخش + پخش در پس‌زمینه + جزیره‌ی پویا
// ======================================================================

class _PlaybackHealthCard extends StatefulWidget {
  const _PlaybackHealthCard();

  @override
  State<_PlaybackHealthCard> createState() => _PlaybackHealthCardState();
}

class _PlaybackHealthCardState extends State<_PlaybackHealthCard>
    with WidgetsBindingObserver {
  PermissionStatus? _notif;
  bool _batteryExempt = false;

  // وضعیت واقعی اعلان از دید خود سیستم (مجوز اندروید ۱۳ یکی است؛ این سوئیچ خود گوشی است)
  bool _systemNotifsEnabled = true;
  bool _channelBlocked = false;

  // دسترسی کامل به فایل‌ها (برای ویرایش/حذف آهنگ)
  bool _fullFileAccess = false;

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
    // بعد از برگشتن از تنظیمات گوشی وضعیت‌ها را دوباره بخوان
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final n = await Permission.notification.status;
      final b = await Permission.ignoreBatteryOptimizations.isGranted;
      final sysNotif = await NativeService.notificationsEnabled();
      final blocked = await NativeService.isPlaybackChannelBlocked();
      final access = await TagEditorService.instance.hasFullAccess();
      if (mounted) {
        setState(() {
          _notif = n;
          _batteryExempt = b;
          _systemNotifsEnabled = sysNotif;
          _channelBlocked = blocked;
          _fullFileAccess = access;
        });
      }
    } catch (_) {}
  }

  Future<void> _fixNotification() async {
    try {
      final s = await Permission.notification.request();
      if (!s.isGranted) {
        // قبلاً «رد» انتخاب شده؛ فقط از تنظیمات گوشی روشن می‌شود
        await openAppSettings();
      }
      await _refresh();
    } catch (_) {}
  }

  Future<void> _fixBattery() async {
    try {
      await Permission.ignoreBatteryOptimizations.request();
      await _refresh();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final notifOk = _notif?.isGranted ?? false;

    // اعلان واقعاً روشن است فقط اگر مجوز اندروید، سوئیچ خودِ سیستم و کانالِ
    // پخش، هر سه درست باشند — دقیقاً همان چیزی که در MIUI گره می‌خورد.
    final systemOk = notifOk && _systemNotifsEnabled && !_channelBlocked;

    return NeuCard(
      style: NeuStyle.raised,
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.notifications_active_rounded,
            title: 'اعلان و پخش در پس‌زمینه',
          ),
          const SizedBox(height: 6),
          const Text(
            'برای دیدن آهنگ در نوار اعلان، کنترل از صفحه‌ی قفل و ادامه‌ی پخش '
            'پس از خروج از اپ، این موارد را روشن نگه دارید.',
            style: TextStyle(
              fontSize: 12,
              height: 1.8,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 10),

          // ---- ۱) اعلان پخش ----
          _HealthRow(
            icon: systemOk
                ? Icons.check_circle_rounded
                : Icons.notifications_off_rounded,
            ok: systemOk,
            title: 'اعلان پخش (نوار اعلان گوشی)',
            subtitle: systemOk
                ? 'فعال — آهنگ و دکمه‌های کنترل در نوار اعلان دیده می‌شود.'
                : (_systemNotifsEnabled && !_channelBlocked
                    ? 'مجوز اعلان داده نشده — روی «روشن کردن» بزنید.'
                    : 'سوئیچ اعلانِ خود گوشی خاموش است؛ با دکمه‌ی روبه‌رو '
                        'آن را در تنظیمات گوشی روشن کنید.'),
            action: systemOk
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CapsuleButton(
                        label: 'روشن کردن',
                        icon: Icons.notifications_rounded,
                        height: 40,
                        fontSize: 12.5,
                        onTap: _fixNotification,
                      ),
                      const SizedBox(width: 8),
                      CapsuleButton(
                        label: 'تنظیمات اعلان گوشی',
                        icon: Icons.settings_rounded,
                        height: 40,
                        fontSize: 12.5,
                        onTap: () async {
                          await NativeService.openAppNotificationSettings();
                          await _refresh();
                        },
                      ),
                    ],
                  ),
          ),

          // ---- ۲) استثنای بهینه‌سازی باتری ----
          _HealthRow(
            icon: _batteryExempt
                ? Icons.battery_saver_rounded
                : Icons.battery_alert_rounded,
            ok: _batteryExempt,
            title: 'پخش بی‌وقفه در پس‌زمینه',
            subtitle: _batteryExempt
                ? 'حالت بهینه‌سازی باتری برای یونا استثنا شده است.'
                : 'بدون این استثنا، MIUI/HyperOS با خاموش‌شدن صفحه پخش را می‌بندد.',
            action: _batteryExempt
                ? null
                : CapsuleButton(
                    label: 'استثنا دادن',
                    icon: Icons.battery_saver_rounded,
                    height: 40,
                    fontSize: 12.5,
                    onTap: _fixBattery,
                  ),
          ),

          // ---- ۳) ویرایش و حذف دائمی آهنگ ----
          _HealthRow(
            icon: _fullFileAccess
                ? Icons.check_circle_rounded
                : Icons.folder_off_rounded,
            ok: _fullFileAccess,
            title: 'ویرایش و حذف دائمی آهنگ',
            subtitle: _fullFileAccess
                ? 'فعال — عنوان/خواننده/آلبوم/کاور را روی خودِ فایل ذخیره '
                    'می‌کنید و می‌توانید آهنگ را برای همیشه حذف کنید.'
                : 'برای نوشتن روی فایل موزیک و حذف دائمی آن، «دسترسی به '
                    'همه‌ی فایل‌ها» لازم است.',
            action: _fullFileAccess
                ? null
                : CapsuleButton(
                    label: 'دادن دسترسی',
                    icon: Icons.folder_rounded,
                    height: 40,
                    fontSize: 12.5,
                    onTap: () async {
                      await TagEditorService.instance.requestFullAccess();
                      await _refresh();
                    },
                  ),
          ),

          const SizedBox(height: 10),
          const Text(
            'نکته‌ی شیائومی/هیپر‌او‌اس: در «مصرف باتری» حالت «بدون محدودیت» را '
            'انتخاب کنید و «خودراه‌اندازی» را روشن کنید — بدون این دو، حتی با '
            'استثنای باتری، پس از چند دقیقه قفل‌بودن صفحه، پخش قطع می‌شود.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.9,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 10),

          // ---- دکمه‌های میان‌بر MIUI ----
          Row(
            children: [
              Expanded(
                child: CapsuleButton(
                  label: 'خودراه‌اندازی (MIUI)',
                  icon: Icons.restart_alt_rounded,
                  height: 42,
                  fontSize: 12,
                  onTap: () => NativeService.openMiuiAutostart(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CapsuleButton(
                  label: 'مصرف باتری (MIUI)',
                  icon: Icons.bolt_rounded,
                  height: 42,
                  fontSize: 12,
                  onTap: () => NativeService.openMiuiBatterySaver(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ردیف وضعیت با دکمه/سوییچ.
class _HealthRow extends StatelessWidget {
  const _HealthRow({
    required this.icon,
    required this.ok,
    required this.title,
    required this.subtitle,
    this.action,
    this.trailing,
  });

  final IconData icon;
  final bool ok;
  final String title;
  final String subtitle;
  final Widget? action;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: ok ? AppColors.accent : AppColors.inkSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.7,
                    color: AppColors.inkSecondary,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 8),
                  action!,
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}
