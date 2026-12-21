import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

/// خطای ملودیفای — پیام فارسیِ خودِ سرویس (اگر باشد) را مستقیم نشان می‌دهیم.
class MelodifyException implements Exception {
  const MelodifyException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// نشست لاگین ملودیفای — یک بار ورود، تا وقتی توکن معتبر باشد می‌ماند.
class MelodifySession {
  const MelodifySession({
    required this.token,
    required this.userId,
    required this.phone,
    this.premium = false,
  });

  factory MelodifySession.fromJson(Map<String, dynamic> json) =>
      MelodifySession(
        token: json['token'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        premium: json['premium'] as bool? ?? false,
      );

  final String token;
  final String userId;
  final String phone;
  final bool premium;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        'userId': userId,
        'phone': phone,
        'premium': premium,
      };
}

/// یکی از فایل‌های mp3 یک ترک ملودیفای (هر کیفیت یک فایل است).
class MelodifyFile {
  const MelodifyFile({
    required this.url,
    required this.quality,
    this.sizeBytes = 0,
  });

  factory MelodifyFile.fromJson(Map<String, dynamic> json) => MelodifyFile(
        url: json['name'] as String? ?? '',
        quality: '${json['quality'] ?? ''}',
        sizeBytes: (json['size'] as num?)?.toInt() ?? 0,
      );

  /// آدرس کامل فایل روی CDN (خود name آدرسِ کامل است).
  final String url;

  /// کیفیت به‌صورت متن — مثل «128» یا «320».
  final String quality;
  final int sizeBytes;

  bool get hasUrl => url.startsWith('http');
}

/// یک ترک از ملودیفای.
class MelodifyTrack {
  const MelodifyTrack({
    required this.id,
    required this.title,
    required this.artists,
    required this.image,
    required this.downloadTitle,
    required this.files,
  });

  factory MelodifyTrack.fromJson(Map<String, dynamic> json) {
    final artists = (json['artists'] as List?)
            ?.map((a) => (a as Map<String, dynamic>)['name'])
            .whereType<String>()
            .toList() ??
        <String>[];
    final files = (json['mp3s'] as List?)
            ?.whereType<Map>()
            .map((m) => MelodifyFile.fromJson(m.cast<String, dynamic>()))
            .where((f) => f.hasUrl)
            .toList() ??
        <MelodifyFile>[];
    return MelodifyTrack(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'].trim()
          : (json['download_title'] as String? ?? 'بدون عنوان'),
      artists: artists,
      image: json['image_large'] as String? ?? json['image'] as String? ?? '',
      downloadTitle:
          json['download_title'] as String? ?? json['title'] as String? ?? '',
      files: files,
    );
  }

  final int id;
  final String title;
  final List<String> artists;
  final String image;
  final String downloadTitle;

  /// همه‌ی کیفیت‌های قابل دانلود (۱۲۸/۳۲۰/...).
  final List<MelodifyFile> files;

  String get artistLabel =>
      artists.isEmpty ? 'ملودیفای' : artists.join('، ');

  /// بهترین فایلِ پیش‌فرض پخش — اولین کیفیت موجود.
  MelodifyFile? get best => files.isEmpty ? null : files.first;

  /// آیا دانلود مستقیم (لینک فایل) دارد؟
  bool get downloadable => files.isNotEmpty;

  /// تبدیل به ترکِ قابل پخش yona — شناسه‌ی منفی تا با MediaStore تداخل نکند.
  Track toTrack(String streamUrl, {int durationMs = 0}) => Track(
        id: -(id + 1000000),
        title: title,
        artist: artistLabel,
        album: 'ملودیفای',
        durationMs: durationMs,
        data: streamUrl,
      );
}

/// کلاینت رسمیِ وب‌سرویس ملودیفای.
///
/// ساختار API از وب‌اپ رسمی ملودیفای (desktop.melodify.app) استخراج شده:
///  - ورود دو مرحله‌ای: کد پیامکی → توکن + شناسه‌ی کاربر (یک بار؛ ذخیره می‌شود)
///  - جستجو / جدیدترین‌ها / محبوب‌ها با POST و بدنه‌ی JSON
///  - لینک فایل‌های mp3 هر ترک در آرایه‌ی mp3s است و مستقیم از CDN
///    با توکن کاربر قابل پخش/دانلود است.
class MelodifyApi {
  MelodifyApi._();

  static const String _base = 'https://melodify.pw/api/desktop/v9';
  static const String _appVersion = '9.1.3';
  static const String _pwaVersion = '9.2.6 Desktop';

  static const String _kSession = 'yona.melodify.session';
  static const String _kDeviceId = 'yona.melodify.device_id';

  static MelodifyApi? _instance;

  static MelodifyApi get instance => _instance ??= MelodifyApi._();

  MelodifySession? _session;
  String _deviceId = '';
  SharedPreferences? _prefs;
  final http.Client _client = http.Client();

  /// آماده‌سازی: بارگذاری نشست و شناسه‌ی دستگاه ذخیره‌شده.
  Future<void> init() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    _deviceId = _prefs!.getString(_kDeviceId) ?? '';
    if (_deviceId.isEmpty) {
      final rnd = math.Random.secure();
      _deviceId = List.generate(
        40,
        (_) => rnd.nextInt(16).toRadixString(16).padLeft(2, '0'),
      ).join();
      unawaited(_prefs!.setString(_kDeviceId, _deviceId));
    }
    final raw = _prefs!.getString(_kSession);
    if (raw != null && raw.isNotEmpty) {
      try {
        final json = jsonDecode(_deobfuscate(raw));
        if (json is Map<String, dynamic>) {
          _session = MelodifySession.fromJson(json);
        }
      } catch (e) {
        debugPrint('melodify session restore failed: $e');
      }
    }
  }

  /// نشست فعلی (null یعنی وارد نشده).
  MelodifySession? get session => _session;

  /// آیا init() حداقل یک بار اجرا شده؟
  bool get initialized => _prefs != null;

  bool get isSignedIn =>
      _session != null &&
      _session!.token.isNotEmpty &&
      _session!.userId.isNotEmpty;

  /// خروج — نشست ذخیره‌شده پاک می‌شود.
  Future<void> signOut() async {
    _session = null;
    if (_prefs != null) await _prefs!.remove(_kSession);
  }

  // ---------------------------------------------------------------- ورود

  /// تبدیل ارقام فارسی/عربی به لاتین.
  static String toEnglishDigits(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    return input.split('').map((ch) {
      final p = persian.indexOf(ch);
      if (p >= 0) return '$p';
      final a = arabic.indexOf(ch);
      if (a >= 0) return '$a';
      return ch;
    }).join();
  }

  /// نرمال‌سازی شماره موبایل به «۰۹xxxxxxxxx»؛ خالی/نامعتبر → null.
  static String? normalizePhone(String raw) {
    var s = toEnglishDigits(raw).replaceAll(RegExp(r'[\s\-()]'), '');
    if (s.startsWith('+98')) s = '0${s.substring(3)}';
    if (s.startsWith('98') && s.length == 12) s = '0${s.substring(2)}';
    if (s.startsWith('9') && s.length == 10) s = '0$s';
    return RegExp(r'^09\d{9}$').hasMatch(s) ? s : null;
  }

  Map<String, String> _headers({bool auth = true}) => <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'app-version': _appVersion,
        'pwa-version': _pwaVersion,
        'device-id': _deviceId,
        'device-name': 'yona Player',
        'user-device-info': 'yona Player on Android',
        if (auth && isSignedIn) ...<String, String>{
          'authorization': _session!.token,
          'user-id': _session!.userId,
        },
      };

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    http.Response? response;
    try {
      response = await _client.post(
        Uri.parse('$_base/$path'),
        headers: _headers(auth: auth),
        body: jsonEncode(body),
      );
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const MelodifyException('پاسخ نامعتبر از ملودیفای');
      }
      if (decoded['done'] != true) {
        // پیام خطای خود سرویس (فارسی) یا خطای عمومی
        final error = decoded['error'];
        String message = 'خطا در ارتباط با ملودیفای';
        if (error is Map && (error['message'] as String?)?.isNotEmpty == true) {
          message = error['message'] as String;
        }
        throw MelodifyException(message);
      }
      return decoded;
    } on MelodifyException {
      rethrow;
    } catch (e) {
      debugPrint('melodify $path failed: $e');
      throw const MelodifyException('اتصال به ملودیفای برقرار نشد');
    }
  }

  /// مرحله‌ی اول ورود: ارسال کد پیامکی به شماره.
  Future<void> requestSms(String phone) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const MelodifyException('شماره موبایل معتبر نیست (مثل ۰۹۱۲۳۴۵۶۷۸۹)');
    }
    await _post('getSms', <String, dynamic>{'phone': normalized}, auth: false);
  }

  /// مرحله‌ی دوم ورود: تأیید کد → ذخیره‌ی همیشگی توکن و شناسه.
  Future<MelodifySession> verifyCode(String phone, String code) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const MelodifyException('شماره موبایل معتبر نیست');
    }
    final digits = toEnglishDigits(code).trim();
    if (digits.length < 4) {
      throw const MelodifyException('کد پیامکی را کامل وارد کنید');
    }
    final decoded = await _post(
      'verifyCode',
      <String, dynamic>{'phone': normalized, 'code': digits},
      auth: false,
    );
    final result = decoded['result'];
    if (result is! Map<String, dynamic>) {
      throw const MelodifyException('پاسخ ورود نامعتبر بود');
    }
    final token = result['token'] as String? ?? '';
    final user = result['user'];
    final userId = user is Map<String, dynamic>
        ? '${user['id'] ?? ''}'
        : (result['user_id'] as String? ?? '');
    if (token.isEmpty || userId.isEmpty) {
      throw const MelodifyException('توکن ورود دریافت نشد');
    }
    _session = MelodifySession(
      token: token,
      userId: userId,
      phone: normalized,
      premium: user is Map<String, dynamic> && user['is_premium'] == true,
    );
    if (_prefs != null) {
      await _prefs!.setString(
        _kSession,
        _obfuscate(jsonEncode(_session!.toJson())),
      );
    }
    return _session!;
  }

  // ------------------------------------------------------------ مرور و جستجو

  List<MelodifyTrack> _parseTracks(Map<String, dynamic> decoded) {
    final result = decoded['result'];
    if (result is! Map) return <MelodifyTrack>[];
    final tracks = result['tracks'];
    if (tracks is! List) return <MelodifyTrack>[];
    return tracks
        .whereType<Map>()
        .map((t) => MelodifyTrack.fromJson(t.cast<String, dynamic>()))
        .where((t) => t.files.isNotEmpty)
        .toList();
  }

  /// جستجوی ترک (تب «آهنگ‌ها»ی ملودیفای — type 1).
  Future<List<MelodifyTrack>> search(String query, {int offset = 0}) async {
    final q = toEnglishDigits(query).trim();
    if (q.length < 2) {
      throw const MelodifyException('برای جستجو حداقل دو حرف لازم است');
    }
    final decoded = await _post(
      'search',
      <String, dynamic>{'q': query.trim(), 'type': 1, 'offset': offset},
    );
    return _parseTracks(decoded);
  }

  /// جدیدترین ترک‌ها.
  Future<List<MelodifyTrack>> newest({int offset = 0}) async => _parseTracks(
        await _post(
          'getNewestTracks',
          <String, dynamic>{
            'featured': 0,
            'language': 'all',
            'offset': offset,
          },
        ),
      );

  /// محبوب‌ترین‌ها (ترند).
  Future<List<MelodifyTrack>> trending({int offset = 0}) async => _parseTracks(
        await _post(
          'getTrendingTracks',
          <String, dynamic>{'offset': offset},
        ),
      );

  // ------------------------------------------------------------ پخش و دانلود

  /// لینک استریم (پخش داخل خود yona) — با توکنِ کاربر امضا می‌شود.
  String streamUrl(MelodifyTrack track) {
    final base = track.best?.url ?? '';
    final now = DateTime.now().millisecondsSinceEpoch;
    return '$base?type=pwa&melodify_token=${_session?.userId ?? ''}'
        '&download_token=${Uri.encodeComponent(_session?.token ?? '')}'
        '&stamp=$now';
  }

  /// لینک دانلود یک کیفیت مشخص.
  String downloadUrl(MelodifyTrack track, MelodifyFile file) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return '${file.url}?type=download'
        '&melodify_token=${_session?.userId ?? ''}'
        '&download_token=${Uri.encodeComponent(_session?.token ?? '')}'
        '&timestamp=$now';
  }

  /// نام فایل پیشنهادی برای دانلود.
  String downloadFileName(MelodifyTrack track, MelodifyFile file) {
    var name = track.downloadTitle;
    if (name.isEmpty || name == 'null') name = track.title;
    name = name.replaceAll(RegExp(r'[/\\:?*"<>|]'), '-').trim();
    final quality = file.quality.isEmpty ? '' : ' (${file.quality})';
    return '$name$quality.mp3';
  }

  // ------------------------------------------------------ ذخیره‌ی مبهم‌شده

  /// رمزنگاری سبک برای این‌که توکن خام در preferences ننویسیم
  /// (shared_preferences رمزنگاری‌شده نیست).
  static String _obfuscate(String value) {
    const key = 'yona-player-melodify-2026';
    final bytes = utf8.encode(value);
    final out = List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ key.codeUnitAt(i % key.length),
    );
    return base64Url.encode(out);
  }

  static String _deobfuscate(String value) {
    const key = 'yona-player-melodify-2026';
    final bytes = base64Url.decode(value);
    final out = List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ key.codeUnitAt(i % key.length),
    );
    return utf8.decode(out);
  }
}
