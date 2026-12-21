import 'dart:io';

import 'package:flutter/services.dart';

/// پل سبک به کد بومی اندروید (YonaNativePlugin.kt).
///
/// فقط اندروید؛ در iOS/iPadOS همه‌ی متدها به‌صورت بی‌صدا false برمی‌گردند.
class NativeService {
  NativeService._();

  static const MethodChannel _channel = MethodChannel('yona/native');

  static bool get _supported => Platform.isAndroid;

  /// شماره‌ی API واقعی اندروید (مثلاً ۳۴ = اندروید ۱۴).
  ///
  /// از کد بومی خوانده می‌شود چون `Platform.operatingSystemVersion`
  /// روی اندروید نسخه‌ی کرنل لینوکس را می‌دهد، نه نسخه‌ی اندروید —
  /// خواندن اشتباهش باعث می‌شد اپ برای «دسترسی همه‌ی فایل‌ها» مجوزِ
  /// اشتباهی بخواهد و حذف دائمی آهنگ کار نکند.
  static Future<int> sdkInt() async {
    if (!_supported) return 0;
    try {
      return await _channel.invokeMethod<int>('sdkInt') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// حذف دائمی فایل + ردیف MediaStore آن — اول حذف مستقیم،
  /// بعد از طریق MediaStore (برای فایل‌هایی که خود اپ ساخته، مثل
  /// دانلودهای Music/Yona، بدون «دسترسی همه‌ی فایل‌ها» هم جواب می‌دهد).
  static Future<bool> deleteFile(String path) async {
    if (!_supported || path.isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'deleteFile',
            <String, dynamic>{'path': path},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// تازه‌سازی MediaStore برای یک مسیر — بعد از ویرایش تگ یا حذف فایل،
  /// اسم/کاور/مدت تازه در همه‌جا (از جمله on_audio_query) دیده می‌شود.
  static Future<bool> scanFile(String path) async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'scanFile',
            <String, dynamic>{'path': path},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// آیا سیستم اجازه‌ی نمایش اعلان به این اپ داده؟
  /// (مجوزِ اندروید ۱۳ یکی است؛ این، سوئیچ خودِ سیستم است)
  static Future<bool> notificationsEnabled() async {
    if (!_supported) return true;
    try {
      return await _channel.invokeMethod<bool>('areNotificationsEnabled') ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// آیا کانال اعلانِ پخش (com.example.lull_player.playback) بسته است؟
  static Future<bool> isPlaybackChannelBlocked() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'isChannelBlocked',
            <String, dynamic>{
              'channelId': 'com.example.lull_player.playback',
            },
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// باز کردن صفحه‌ی «اعلان‌های این اپ» در تنظیمات گوشی.
  static Future<bool> openAppNotificationSettings() async {
    if (!_supported) return false;
    try {
      return await _channel
              .invokeMethod<bool>('openAppNotificationSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// باز کردن صفحه‌ی «خودراه‌اندازی» در امنیت‌سنج شیائومی (MIUI/HyperOS).
  static Future<bool> openMiuiAutostart() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openMiuiAutostart') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// باز کردن صفحه‌ی «مصرف باتری» (بدون محدودیت) در شیائومی.
  static Future<bool> openMiuiBatterySaver() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openMiuiBatterySaver') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// انتقال فایل موقتِ دانلودشده به پوشه‌ی عمومی Music/Yona.
  ///
  /// در اندروید ۱۰+ از طریق MediaStore انجام می‌شود (بدون مجوز اضافه) و
  /// فایل بلافاصله وارد MediaStore.Audio — یعنی همان کتابخانه‌ی خودمان —
  /// می‌شود. خروجی: مسیر نهایی فایل، یا رشته‌ی خالی در خطا.
  static Future<String> saveToMusic(
    String name,
    String tempPath, {
    String mime = 'audio/mpeg',
  }) async {
    if (!_supported) return '';
    try {
      return await _channel.invokeMethod<String>(
            'saveToMusic',
            <String, dynamic>{'name': name, 'tempPath': tempPath, 'mime': mime},
          ) ??
          '';
    } catch (_) {
      return '';
    }
  }
}
