import 'dart:io';
import 'dart:ui' as ui;

import 'package:audiotags/audiotags.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/track.dart';
import 'native_service.dart';

/// نتیجه‌ی یک عملیات فایل: موفق؟ + پیام فارسی + ترکِ به‌روزشده.
class TagEditResult {
  const TagEditResult({
    required this.ok,
    required this.message,
    this.updated,
  });

  final bool ok;
  final String message;
  final Track? updated;
}

/// ویرایش و حذف دائمی فایل‌های موزیک.
///
/// - نوشتن عنوان/خواننده/آلبوم/کاور داخل خودِ فایل (تگ ID3/MP4/FLAC/…)
///   با کتابخانه‌ی بومی audiotags (کرِیت lofty) — یعنی تغییرها در همه‌ی
///   پخش‌کننده‌های گوشی دیده می‌شوند، نه فقط در یونا.
/// - حذف دائمی فایل از حافظه.
/// - بعد از هر دو، MediaStore تازه‌سازی می‌شود تا کتابخانه فوراً درست شود.
class TagEditorService {
  TagEditorService._();

  static final TagEditorService instance = TagEditorService._();

  // ------------------------------------------------------------------
  // دسترسی
  // ------------------------------------------------------------------

  /// آیا اجازه‌ی نوشتن/حذف فایل موزیک‌ها را داریم؟
  /// اندروید ۱۱+ = «دسترسی به همه‌ی فایل‌ها»؛ اندروید ۱۰ و پایین‌تر = storage.
  Future<bool> hasFullAccess() async {
    if (!Platform.isAndroid) return true;
    try {
      if (await Permission.manageExternalStorage.isGranted) return true;
      // اندروید ۱۰ و پایین‌تر — شماره‌ی API واقعی از کد بومی
      final sdk = await NativeService.sdkInt();
      if (sdk > 0 && sdk < 30) {
        return Permission.storage.isGranted;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// درخواست دسترسی — خروجی: داده شد؟
  Future<bool> requestFullAccess() async {
    if (!Platform.isAndroid) return true;
    try {
      final sdk = await NativeService.sdkInt();
      if (sdk > 0 && sdk < 30) {
        final s = await Permission.storage.request();
        return s.isGranted;
      }
      // اندروید ۱۱+ (یا اگر API معلوم نشد، مسیر مدرن) — پنجره‌ی
      // «دسترسی به همه‌ی فایل‌ها» تنظیمات گوشی باز می‌شود
      final s = await Permission.manageExternalStorage.request();
      return s.isGranted;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------------
  // ویرایش
  // ------------------------------------------------------------------

  /// نوشتن اطلاعات تازه در فایل. فقط فیلدهایی که خالی نباشند تغییر می‌کنند.
  /// [artworkBytes] اگر داده شود، کاور فایل جابه‌جا می‌شود.
  Future<TagEditResult> editTrack(
    Track track, {
    String? title,
    String? artist,
    String? album,
    Uint8List? artworkBytes,
  }) async {
    if (!await hasFullAccess()) {
      return const TagEditResult(
        ok: false,
        message: 'دسترسی به فایل‌ها داده نشده است',
      );
    }

    final path = track.data;
    final newTitle = title?.trim() ?? '';
    final newArtist = artist?.trim() ?? '';
    final newAlbum = album?.trim() ?? '';
    if (newTitle.isEmpty && newArtist.isEmpty && newAlbum.isEmpty) {
      return const TagEditResult(
        ok: false,
        message: 'حداقل یک فیلد را پر کنید',
      );
    }

    try {
      // ۱) تگ فعلی را بخوان تا فیلدهایی که تغییر نمی‌کنند حفظ شوند
      //    (audiotags کل تگ را بازنویسی می‌کند).
      final old = await AudioTags.read(path);

      final mergedTitle =
          newTitle.isNotEmpty ? newTitle : (old?.title ?? track.title);
      final mergedArtist =
          newArtist.isNotEmpty ? newArtist : (old?.trackArtist ?? track.artist);
      final mergedAlbum =
          newAlbum.isNotEmpty ? newAlbum : (old?.album ?? track.album);

      final pictures = artworkBytes != null
          ? <Picture>[
              Picture(
                pictureType: PictureType.coverFront,
                mimeType: MimeType.png,
                bytes: artworkBytes,
              ),
            ]
          : (old?.pictures ?? <Picture>[]);

      final tag = Tag(
        title: mergedTitle,
        trackArtist: mergedArtist,
        album: mergedAlbum,
        albumArtist: old?.albumArtist,
        genre: old?.genre,
        year: old?.year,
        trackNumber: old?.trackNumber,
        trackTotal: old?.trackTotal,
        discNumber: old?.discNumber,
        discTotal: old?.discTotal,
        duration: old?.duration ?? track.durationMs,
        pictures: pictures,
      );

      // ۲) نوشتن روی فایل
      await AudioTags.write(path, tag);

      // ۳) تازه‌سازی MediaStore تا اسم/کاور تازه همه‌جا دیده شود
      await NativeService.scanFile(path);

      return TagEditResult(
        ok: true,
        message: 'ذخیره شد',
        updated: track.copyWith(
          title: mergedTitle,
          artist: mergedArtist,
          album: mergedAlbum,
        ),
      );
    } catch (e) {
      debugPrint('editTrack failed: $e');
      return TagEditResult(
        ok: false,
        message: 'نوشتن روی فایل ممکن نشد — ${_friendlyError(e)}',
      );
    }
  }

  // ------------------------------------------------------------------
  // حذف دائمی
  // ------------------------------------------------------------------

  /// حذف همیشگی فایل از حافظه‌ی گوشی. خروجی: موفق؟
  ///
  /// اول کانال بومی امتحان می‌شود (حذف مستقیم + پاک‌کردن ردیف
  /// MediaStore — برای فایل‌هایی که خود اپ ساخته بدون مجوز اضافه
  /// هم جواب می‌دهد)؛ بعد مسیر کلاسیک فایل.
  ///
  /// همه‌ی مراحل سقفِ زمانی دارند تا اگر کانال بومی جواب نداد،
  /// رابط کاربری برای همیشه در حالت «در حال حذف» نماند.
  Future<TagEditResult> deleteTrack(Track track) async {
    final path = track.data;
    if (path.isEmpty) {
      return const TagEditResult(
        ok: false,
        message: 'مسیر فایل معتبر نیست',
      );
    }

    // مرحله ۱: کانال بومی — حذف مستقیم + پاک‌کردن ردیف MediaStore
    if (Platform.isAndroid) {
      try {
        final ok = await NativeService.deleteFile(path)
            .timeout(const Duration(seconds: 12));
        if (ok) {
          return const TagEditResult(ok: true, message: 'آهنگ حذف شد');
        }
      } catch (_) {
        // پاسخ نیامد یا کانال در دسترس نیست — به مراحل بعدی می‌رویم
      }
    }

    if (!await hasFullAccess()) {
      return const TagEditResult(
        ok: false,
        message: 'دسترسی به فایل‌ها داده نشده است',
      );
    }
    try {
      final file = File(path);
      if (await file.exists().timeout(const Duration(seconds: 5))) {
        await file.delete().timeout(const Duration(seconds: 8));
      }
      // اسکن مسیرِ خالی، ردیف MediaStore را هم حذف می‌کند
      try {
        await NativeService.scanFile(path)
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
      return const TagEditResult(ok: true, message: 'آهنگ حذف شد');
    } catch (e) {
      debugPrint('deleteTrack failed: $e');
      return const TagEditResult(
        ok: false,
        message: 'حذف فایل ممکن نشد',
      );
    }
  }

  // ------------------------------------------------------------------
  // آماده‌سازی کاور انتخابی
  // ------------------------------------------------------------------

  /// هر تصویری از گالری (JPEG/PNG/WebP/HEIC…) را به PNG استاندارد تبدیل
  /// می‌کند تا تگ همیشه سالم نوشته شود (audiotags فقط png/jpeg/… می‌فهمد).
  Future<Uint8List?> normalizeArtwork(Uint8List source) async {
    try {
      final codec = await ui.instantiateImageCodec(
        source,
        targetWidth: 1000, // کاور بزرگ‌تر از این لازم نیست؛ حجم فایل نصف می‌شود
      );
      final frame = await codec.getNextFrame();
      final data =
          await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      return data.buffer.asUint8List();
    } catch (e) {
      debugPrint('normalizeArtwork failed: $e');
      return source; // شاید خودش PNG/JPEG سالم باشد
    }
  }

  static String _friendlyError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('read only') || s.contains('ero fs') || s.contains('permission')) {
      return 'فایل فقط‌خواندنی است یا دسترسی ناکافی است';
    }
    if (s.contains('notags')) {
      return 'این فایل تگ ندارد';
    }
    if (s.contains('format') || s.contains('unsupported')) {
      return 'فرمت این فایل پشتیبانی نمی‌شود';
    }
    return 'خطای فایل';
  }
}
