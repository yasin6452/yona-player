import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_colors.dart';
import '../widgets/capsule_button.dart';
import 'preferences_service.dart';

/// مدیریت مجوزهای «سلامت پخش»:
/// ۱) اعلان اندروید ۱۳+ (بدون آن، نه اعلانی دیده می‌شود نه سرویس پس‌زمینه دوام می‌آورد)
/// ۲) استثنای بهینه‌سازی باتری (حیاتی برای MIUI/HyperOS که اپ‌های پس‌زمینه را می‌کشد)
///
/// نکته‌ی مهم: اگر کاربر دو بار «رد» بزند، مجوز اعلان به حالت
/// «permanentlyDenied» می‌رود و از آن به بعد request() بی‌صدا هیچ کاری نمی‌کند؛
/// تنها راه، هدایت کاربر به تنظیمات گوشی است — همین چرخه‌ی بی‌پایان باعث
/// «نشان داده نشدن نوتیف» در اپ می‌شد.
class PermissionsService {
  PermissionsService._(this._preferences);

  static PermissionsService? _instance;

  /// [navigatorKey] باید از MaterialApp تزریق شود تا بتوانیم دیالوگ تم‌دار
  /// نمایش دهیم (حتی وقتی از دل Provider — بدون BuildContext — صدا زده شویم).
  static void init({
    required PreferencesService preferences,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    _instance ??= PermissionsService._(preferences);
    _instance!._navigatorKey = navigatorKey;
  }

  static PermissionsService get instance {
    final s = _instance;
    assert(s != null, 'PermissionsService.init should be called in main()');
    return s!;
  }

  final PreferencesService _preferences;
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _showingDialog = false;

  // ------------------------------------------------------------------
  // اعلان پخش
  // ------------------------------------------------------------------

  /// وضعیت فعلی مجوز اعلان.
  Future<PermissionStatus> notificationStatus() async {
    try {
      return Permission.notification.status;
    } catch (_) {
      return PermissionStatus.denied;
    }
  }

  /// درخواست بی‌سروصدا در زمان راه‌اندازی — فقط اگر قبلاً به‌کل رد نشده
  /// باشد (permanentlyDenied) دیالوگ سیستم را نشان می‌دهد.
  Future<void> ensureNotificationAtStartup() async {
    if (!Platform.isAndroid) return;
    try {
      final status = await Permission.notification.status;
      if (status.isGranted || status.isPermanentlyDenied) return;
      await Permission.notification.request();
    } catch (_) {}
  }

  /// تضمین مجوز اعلان در اولین پخش:
  /// - داده شده → هیچ.
  /// - یک‌بار رد شده → دیالوگ سیستم.
  /// - برای همیشه رد شده → دیالوگ تم‌دار + دکمه‌ی «رفتن به تنظیمات».
  Future<void> ensureNotificationForPlayback() async {
    if (!Platform.isAndroid) return;
    try {
      var status = await Permission.notification.status;
      if (status.isGranted) return;

      if (status.isPermanentlyDenied || status.isRestricted) {
        final asked =
            _preferences.loadPermissionAsked(PreferencesService.kNotifAskedKey);
        if (asked) return;
        await _preferences.savePermissionAsked(
          PreferencesService.kNotifAskedKey,
          value: true,
        );
        await _showFixDialog(
          title: 'اعلان پخش خاموش است',
          body: 'برای دیدن آهنگ در نوار اعلان و کنترل پخش از آنجا (و ادامه‌ی '
              'پخش وقتی از اپ خارج می‌شوید)، اجازه‌ی اعلان لازم است.\n'
              'چون قبلاً «رد» انتخاب شده، فقط از تنظیمات گوشی روشن می‌شود.',
          buttonLabel: 'رفتن به تنظیمات',
        );
        await openAppSettings();
        return;
      }

      // ردِ ساده: دیالوگ سیستم را یک بار نشان بده
      final asked =
          _preferences.loadPermissionAsked(PreferencesService.kNotifAskedKey);
      status = await Permission.notification.request();
      if (!asked) {
        await _preferences.savePermissionAsked(
          PreferencesService.kNotifAskedKey,
          value: true,
        );
      }
    } catch (_) {}
  }

  // ------------------------------------------------------------------
  // بهینه‌سازی باتری (پخش در پس‌زمینه روی MIUI/HyperOS)
  // ------------------------------------------------------------------

  /// آیا اپ از لیست بهینه‌سازی باتری خارج شده؟
  Future<bool> isBatteryExempt() async {
    try {
      return await Permission.ignoreBatteryOptimizations.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// یک بار در عمر اپ: دیالوگ توضیحی + درخواست استثنای باتری.
  /// روی شیائومی/ردمی بدون این استثنا، سیستم به‌محض خاموش‌شدن صفحه یا خروج
  /// از اپ، سرویس پخش را می‌کشد.
  Future<void> ensureBatteryExemption() async {
    if (!Platform.isAndroid) return;
    try {
      if (await isBatteryExempt()) return;
      final asked =
          _preferences.loadPermissionAsked(PreferencesService.kBatteryAskedKey);
      if (asked) return;
      await _preferences.savePermissionAsked(
        PreferencesService.kBatteryAskedKey,
        value: true,
      );
      final fix = await _showFixDialog(
        title: 'پخش بی‌وقفه در پس‌زمینه',
        body: 'برای اینکه موزیک با خروج از اپ یا خاموش‌شدن صفحه قطع نشود، '
            'یونای پلیر را از «بهینه‌سازی باتری» خارج می‌کنیم. '
            'در پنجره‌ی بعدی روی «اجازه» بزنید.',
        buttonLabel: 'اجازه می‌دهم',
      );
      if (fix) {
        await Permission.ignoreBatteryOptimizations.request();
      }
    } catch (_) {}
  }

  // ------------------------------------------------------------------
  // دیالوگ تم‌دار
  // ------------------------------------------------------------------

  /// دیالوگ توضیحی نئومورفیک؛ خروجی true = کاربر دکمه‌ی تأیید را زد.
  Future<bool> _showFixDialog({
    required String title,
    required String body,
    required String buttonLabel,
  }) async {
    final key = _navigatorKey;
    if (key == null) return false;
    final context = key.currentContext;
    if (context == null) return false;
    if (_showingDialog) return false;
    _showingDialog = true;
    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.music_note_rounded,
                        color: AppColors.accent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.9,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text(
                          'بعداً',
                          style: TextStyle(color: AppColors.inkSecondary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CapsuleButton(
                        label: buttonLabel,
                        icon: Icons.check_rounded,
                        height: 44,
                        fontSize: 13.5,
                        onTap: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return result ?? false;
    } finally {
      _showingDialog = false;
    }
  }
}
