import 'dart:io';

import 'package:flutter/services.dart';

/// پل سبک به کد بومی اندروید (YonaNativePlugin.kt).
///
/// فقط اندروید؛ در iOS/iPadOS همه‌ی متدها به‌صورت بی‌صدا false برمی‌گردند.
class NativeService {
  NativeService._();

  static const MethodChannel _channel = MethodChannel('yona/native');

  static bool get _supported => Platform.isAndroid;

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
}
