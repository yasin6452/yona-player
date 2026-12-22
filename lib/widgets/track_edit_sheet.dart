import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/dark_mode.dart' show KeepHue;
import '../models/track.dart';
import '../services/tag_editor_service.dart';
import '../state/library_provider.dart';
import 'blob.dart';
import 'capsule_button.dart';
import 'neu_card.dart';
import 'pressable.dart';
import 'track_artwork.dart';

/// شیت «ویرایش اطلاعات آهنگ»: عنوان/خواننده/آلبوم + تعویض کاور از گالری
/// + حذف دائمی فایل — همه روی خودِ فایل ذخیره می‌شوند (نه فقط در اپ).
Future<void> showTrackEditSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => _TrackEditSheet(track: track),
  );
}

class _TrackEditSheet extends StatefulWidget {
  const _TrackEditSheet({required this.track});

  final Track track;

  @override
  State<_TrackEditSheet> createState() => _TrackEditSheetState();
}

class _TrackEditSheetState extends State<_TrackEditSheet> {
  late final TextEditingController _title =
      TextEditingController(text: widget.track.title);
  late final TextEditingController _artist =
      TextEditingController(text: widget.track.artist);
  late final TextEditingController _album =
      TextEditingController(text: widget.track.album);

  /// کاور تازه انتخاب‌شده از گالری (اگر کاربر عوضش کند).
  Uint8List? _newArt;

  bool _busy = false;
  String _busyMessage = '…در حال نوشتن روی فایل';

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _album.dispose();
    super.dispose();
  }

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
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  /// انتخاب کاور از گالری و نرمال‌سازی به PNG برای نوشتن داخل فایل.
  Future<void> _pickArtwork() async {
    if (_busy) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 90,
      );
      if (picked == null) return;
      final raw = await picked.readAsBytes();
      final normalized =
          await TagEditorService.instance.normalizeArtwork(raw);
      if (!mounted) return;
      if (normalized == null || normalized.isEmpty) {
        _toast('این تصویر خوانده نشد؛ یکی دیگر را امتحان کنید');
        return;
      }
      setState(() => _newArt = normalized);
    } catch (_) {
      if (mounted) _toast('بازکردن گالری ممکن نشد');
    }
  }

  /// قبل از ذخیره/حذف: اگر «دسترسی به همه‌ی فایل‌ها» نداریم، یک دیالوگ
  /// توضیحی تم‌دار نشان می‌دهیم و بعد مجوز را درخواست می‌کنیم.
  Future<bool> _ensureAccess() async {
    if (await TagEditorService.instance.hasFullAccess()) return true;
    final granted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Padding(
          padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.folder_shared_rounded,
                    color: AppColors.accent, size: 22),
                SizedBox(width: 8),
                Text(
                  'دسترسی به فایل‌ها',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'برای ذخیره‌ی اطلاعات روی خودِ فایل موزیک (و حذف دائمی آن)، '
              'اندروید اجازه‌ی «دسترسی به همه‌ی فایل‌ها» می‌خواهد. '
              'در پنجره‌ی بعدی برای yona Player روشنش کنید.',
              style: TextStyle(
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
                  label: 'اجازه می‌دهم',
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
    );
    if (granted != true) return false;
    return TagEditorService.instance.requestFullAccess();
  }

  /// نوشتن اطلاعات روی فایل و هم‌زمان‌کردن کتابخانه/صف/اعلان.
  Future<void> _save() async {
    if (_busy) return;
    if (!await _ensureAccess()) return;
    setState(() {
      _busy = true;
      _busyMessage = '…در حال نوشتن روی فایل';
    });

    final library = context.read<LibraryProvider>();
    final result = await TagEditorService.instance.editTrack(
      widget.track,
      title: _title.text,
      artist: _artist.text,
      album: _album.text,
      artworkBytes: _newArt,
    );

    if (!mounted) return;
    if (!result.ok) {
      setState(() => _busy = false);
      _toast(result.message);
      return;
    }

    if (result.updated != null) {
      // MediaStore چند لحظه وقت می‌خواهد؛ بعدش اسکن خاموشِ خودمان هم ردیف‌ها را
      // با اسم تازه هماهنگ می‌کند.
      await library.applyTrackEdit(result.updated!);
      library.refresh();
    }
    if (mounted) {
      Navigator.of(context).pop();
      _toast('اطلاعات آهنگ ذخیره شد');
    }
  }

  /// حذف دائمی فایل — با تأیید دومرحله‌ای.
  ///
  /// اول بدون پنجره‌ی مجوز امتحان می‌کنیم (برای فایل‌هایی که خود اپ
  /// ساخته — مثل دانلودهای Music/Yona — اندروید اجازه‌ی حذف را بدون
  /// «دسترسی همه‌ی فایل‌ها» می‌دهد)؛ اگر نشود، بعد از دادن دسترسی یک
  /// بار دیگر امتحان می‌شود.
  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KeepHue(
                child: Row(
                  children: [
                    Icon(Icons.delete_forever_rounded,
                        color: Color(0xFFE5484D), size: 24),
                    SizedBox(width: 8),
                    Text(
                      'حذف دائمی آهنگ',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '«${widget.track.title}» برای همیشه از حافظه‌ی گوشی پاک '
                'می‌شود و برگشتنی نیست. مطمئن هستید؟',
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
                      'انصراف',
                      style: TextStyle(color: AppColors.inkSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CapsuleButton(
                    label: 'حذف کن',
                    icon: Icons.delete_forever_rounded,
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
    );
    if (confirmed != true) return;

    final library = context.read<LibraryProvider>();
    setState(() {
      _busy = true;
      _busyMessage = '…در حال حذف فایل';
    });

    var ok = false;
    var message = 'حذف فایل ممکن نشد';
    try {
      // مرحله ۱: امتحان اول (فایل‌های خود اپ بدون مجوز اضافه حذف می‌شوند)
      var result = await TagEditorService.instance.deleteTrack(widget.track);

      // مرحله ۲: اگر نشد، دسترسی بگیر و یک بار دیگر امتحان کن
      if (!result.ok && await _ensureAccess()) {
        result = await TagEditorService.instance.deleteTrack(widget.track);
      }
      ok = result.ok;
      message = result.message;

      if (ok) {
        // از همه‌ی لیست‌ها، صف پخش و اعلان پاک شود؛ اگر همان آهنگ
        // در حال پخش بود، پخش‌کننده خودکار به آهنگ بعدی می‌رود.
        // اگر بازسازی صف برای لحظه‌ای گیر کرد، شیت و UI نباید باز بمانند
        // (همان «گیر کردن روی صفحه‌ی حذف») — سقفِ انتظار محدود است.
        await library
            .removeTrack(widget.track)
            .timeout(const Duration(seconds: 8), onTimeout: () {});
        library.refresh();
      }
    } catch (e) {
      ok = false;
      message = 'حذف فایل ممکن نشد — دوباره امتحان کنید';
    } finally {
      // هرچه شد، حالت «مشغول» حتماً برداشته می‌شود — دیگر در لوپ نمی‌ماند
      if (mounted) setState(() => _busy = false);
    }

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      _toast('آهنگ برای همیشه حذف شد');
    } else {
      _toast(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.all(14),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 34,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SingleChildScrollView(
            child: AbsorbPointer(
              absorbing: _busy,
              child: Opacity(
                opacity: _busy ? 0.6 : 1,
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
                      'ویرایش اطلاعات آهنگ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- کاور (لمس = تعویض از گالری) ----
                    Center(
                      child: GestureDetector(
                        onTap: _pickArtwork,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                if (_newArt != null)
                                  ClipPath(
                                    clipper: BlobClipper(seed: 3),
                                    child: Image.memory(
                                      _newArt!,
                                      width: 108,
                                      height: 108,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                else
                                  TrackArtwork(
                                    track: widget.track,
                                    size: 108,
                                  ),
                                if (!_busy)
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: const BoxDecoration(
                                        gradient: AppColors.accentGradient,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.photo_camera_rounded,
                                        size: 17,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _newArt == null
                                  ? 'برای تعویض کاور، تصویر را لمس کنید'
                                  : 'کاور تازه انتخاب شد',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _Field(label: 'عنوان', controller: _title),
                    const SizedBox(height: 10),
                    _Field(label: 'خواننده', controller: _artist),
                    const SizedBox(height: 10),
                    _Field(label: 'آلبوم', controller: _album),
                    const SizedBox(height: 20),

                    // ---- دکمه‌ها ----
                    if (_busy)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          _busyMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    CapsuleButton(
                      label: 'ذخیره‌ی تغییرات',
                      icon: Icons.check_rounded,
                      height: 50,
                      fontSize: 14.5,
                      onTap: _save,
                    ),
                    const SizedBox(height: 10),
                    _DangerDeleteButton(onTap: _delete),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        NeuCard(
          style: NeuStyle.recessed,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 14.5, color: AppColors.ink),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _DangerDeleteButton extends StatelessWidget {
  const _DangerDeleteButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      squash: 0.10,
      // KeepHue: قرمز «خطر» در هر پوسته‌ای قرمز می‌ماند
      child: KeepHue(
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: const Color(0xFFE5484D).withValues(alpha: 0.45),
            ),
          ),
          child: const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_forever_rounded,
                    size: 19, color: Color(0xFFE5484D)),
                SizedBox(width: 8),
                Text(
                  'حذف دائمی از حافظه‌ی گوشی',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE5484D),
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
