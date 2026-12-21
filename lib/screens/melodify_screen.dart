import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';
import '../models/track.dart';
import '../services/download_service.dart';
import '../services/melodify_api.dart';
import '../state/player_provider.dart';
import '../widgets/blob.dart';
import '../widgets/downloads_pill.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/progress_ring.dart';

/// صفحه‌ی ملودیفای — جستجو و جدیدترین‌های ملودیفای، پخش داخل خود yona
/// و دانلود مستقیم به کتابخانه.
///
/// ورود: شماره‌ی موبایل + کد پیامکی، فقط یک بار — توکن ذخیره می‌شود
/// و دفعات بعدی بدون ورود مستقیم کار می‌کند.
class MelodifyScreen extends StatefulWidget {
  const MelodifyScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const MelodifyScreen());

  @override
  State<MelodifyScreen> createState() => _MelodifyScreenState();
}

enum _Mode { newest, trending, search }

class _MelodifyScreenState extends State<MelodifyScreen> {
  final MelodifyApi _api = MelodifyApi.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  bool _booting = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  _Mode _mode = _Mode.newest;
  String _query = '';
  List<MelodifyTrack> _tracks = <MelodifyTrack>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    await _api.init();
    if (!mounted) return;
    setState(() => _booting = false);
    if (_api.isSignedIn) {
      await _load(_Mode.newest);
    }
  }

  Future<void> _load(_Mode mode, {String? query}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _mode = mode;
      if (query != null) _query = query;
      if (mode != _Mode.search) _searchCtrl.clear();
    });
    try {
      final items = switch (mode) {
        _Mode.newest => await _api.newest(),
        _Mode.trending => await _api.trending(),
        _Mode.search => await _api.search(_query),
      };
      if (!mounted) return;
      setState(() {
        _tracks = items;
        _hasMore = items.length >= 20;
      });
    } on MelodifyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'خطای غیرمنتظره در دریافت فهرست');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading || _tracks.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final offset = _tracks.length;
      final items = switch (_mode) {
        _Mode.newest => await _api.newest(offset: offset),
        _Mode.trending => await _api.trending(offset: offset),
        _Mode.search => await _api.search(_query, offset: offset),
      };
      if (!mounted) return;
      setState(() {
        _tracks.addAll(items);
        _hasMore = items.isNotEmpty;
      });
    } catch (_) {
      // بی‌صدا — بعداً با اسکرول دوباره تلاش می‌شود
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  // ---------------------------------------------------------------- پخش

  void _play(int index) {
    final player = context.read<PlayerProvider>();
    final List<Track> queue = _tracks
        .map((t) => t.toTrack(_api.streamUrl(t)))
        .toList(growable: false);
    if (queue.isEmpty) return;
    player.playQueue(queue, startIndex: index);
  }

  // --------------------------------------------------------------- دانلود

  void _download(MelodifyTrack track) {
    final downloads = context.read<DownloadsProvider>();
    if (!track.downloadable) {
      _toast('این آهنگ لینک دانلود ندارد');
      return;
    }
    if (track.files.length == 1) {
      _enqueue(track, track.files.first, downloads);
      return;
    }
    // چند کیفیت → برگه‌ی انتخاب کیفیت
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _QualitySheet(
        track: track,
        onPick: (file) {
          Navigator.of(sheetContext).pop();
          _enqueue(track, file, downloads);
        },
      ),
    );
  }

  void _enqueue(
    MelodifyTrack track,
    MelodifyFile file,
    DownloadsProvider downloads,
  ) {
    // همان آهنگ قبلاً کامل دانلود شده؟ (لینک‌ها هر بار به‌خاطر timestamp
    // فرق دارند، پس با نام تطبیق می‌دهیم)
    final alreadyDone = downloads.tasks.any(
      (t) => t.state == DownloadState.done && t.label == track.title,
    );
    if (alreadyDone) {
      _toast('این آهنگ قبلاً دانلود شده و در کتابخانه است');
      return;
    }
    final url = _api.downloadUrl(track, file);
    if (downloads.contains(url)) {
      _toast('همین فایل قبلاً در صف دانلود است');
      return;
    }
    downloads.enqueue(
      url: url,
      fileName: _api.downloadFileName(track, file),
      label: track.title,
    );
    _toast('«${track.title}» به صف دانلود اضافه شد');
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------- ساخت

  @override
  Widget build(BuildContext context) {
    final signedIn = _api.isSignedIn;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 6),
              _buildHeader(context, signedIn),
              const SizedBox(height: 10),
              if (_booting)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (!signedIn)
                Expanded(
                  child: _LoginPanel(
                    api: _api,
                    onDone: () => _load(_Mode.newest),
                  ),
                )
              else ...[
                _buildSearchRow(),
                const SizedBox(height: 10),
                _buildTabs(),
                const SizedBox(height: 6),
                Expanded(child: _buildList()),
                const DownloadsPill(),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool signedIn) {
    final session = _api.session;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          NeuButton(
            icon: Icons.arrow_back_rounded,
            size: 46,
            iconSize: 24,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 12),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8E5BFF), Color(0xFF6E3AE0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8E5BFF).withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ملودیفای',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'جستجو، پخش و دانلود آهنگ',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkSecondary),
              ),
            ],
          ),
          const Spacer(),
          if (signedIn) ...[
            NeuCard(
              style: NeuStyle.recessed,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  Icon(
                    session?.premium == true
                        ? Icons.workspace_premium_rounded
                        : Icons.verified_rounded,
                    size: 15,
                    color: session?.premium == true
                        ? const Color(0xFF8E5BFF)
                        : AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    session?.phone ?? '',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            NeuButton(
              icon: Icons.logout_rounded,
              size: 42,
              iconSize: 19,
              tooltip: 'خروج از ملودیفای',
              iconColor: AppColors.inkSecondary,
              onTap: () async {
                await _api.signOut();
                if (mounted) setState(() => _tracks.clear());
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: NeuCard(
              style: NeuStyle.recessed,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  if (v.trim().length >= 2) _load(_Mode.search, query: v.trim());
                },
                decoration: const InputDecoration(
                  hintText: 'جستجوی آهنگ یا خواننده…',
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(width: 10),
          NeuButton(
            icon: Icons.search_rounded,
            size: 52,
            iconSize: 24,
            onTap: () {
              final v = _searchCtrl.text.trim();
              if (v.length >= 2) _load(_Mode.search, query: v);
              else _toast('برای جستجو حداقل دو حرف لازم است');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    Widget chip(String label, _Mode mode) {
      final active = _mode == mode;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: GestureDetector(
          onTap: () {
            if (mode != _Mode.search) _load(mode);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              gradient: active ? AppColors.accentGradient : null,
              color: active ? null : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                if (active) ...AppShadows.glow(blur: 12),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.inkSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          chip('جدیدترین', _Mode.newest),
          chip('محبوب‌ترین‌ها', _Mode.trending),
          if (_mode == _Mode.search)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: GestureDetector(
                onTap: () => _load(_Mode.newest),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E5BFF).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '«$_query»',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8E5BFF),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFF8E5BFF),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(height: 14),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 18),
              NeuButton(
                icon: Icons.refresh_rounded,
                size: 52,
                iconSize: 24,
                onTap: () => _load(_mode),
              ),
            ],
          ),
        ),
      );
    }
    if (_tracks.isEmpty) {
      return const Center(
        child: Text(
          'چیزی پیدا نشد',
          style: TextStyle(fontSize: 13.5, color: AppColors.inkSecondary),
        ),
      );
    }
    return NotificationListener<ScrollEndNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 500) _loadMore();
        return false;
      },
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
        itemCount: _tracks.length + 1,
        itemBuilder: (context, i) {
          if (i == _tracks.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: _loadingMore
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : (!_hasMore && _tracks.length > 20
                        ? const Text(
                            'به پایان فهرست رسیدید',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          )
                        : const SizedBox.shrink()),
              ),
            );
          }
          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: _TrackTile(
              track: _tracks[i],
              onPlay: () => _play(i),
              onDownload: () => _download(_tracks[i]),
            ),
          );
        },
      ),
    );
  }
}

// ----------------------------------------------------------------------
// کاشی یک آهنگ ملودیفای
// ----------------------------------------------------------------------

class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.track,
    required this.onPlay,
    required this.onDownload,
  });

  final MelodifyTrack track;
  final VoidCallback onPlay;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final downloads = context.watch<DownloadsProvider>();
    final matching = downloads.tasks
        .where((t) => t.label == track.title)
        .toList(growable: false);
    DownloadTask? task;
    for (final t in matching) {
      if (t.state == DownloadState.running) {
        task = t;
        break;
      }
    }
    task ??= matching.isEmpty ? null : matching.first;

    return NeuCard(
      style: NeuStyle.raised,
      radius: 22,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          // کاور دایره‌ای — تصویر ملودیفای یا حباب ژل‌ای تم
          GestureDetector(
            onTap: onPlay,
            child: SizedBox(
              width: 54,
              height: 54,
              child: _RemoteArtwork(image: track.image, seed: track.id),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPlay,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    track.artistLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (task != null && task.state == DownloadState.running) ...[
            SizedBox(
              width: 36,
              height: 36,
              child: ProgressRing(
                size: 36,
                progress: task.progress <= 0 ? 0.02 : task.progress,
                stroke: 3,
                showTicks: false,
                showHand: false,
                child: Center(
                  child: Text(
                    '${(task.progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ] else ...[
            NeuButton(
              icon: Icons.play_arrow_rounded,
              size: 42,
              iconSize: 26,
              tooltip: 'پخش',
              onTap: onPlay,
            ),
            const SizedBox(width: 8),
            NeuButton(
              icon: task != null && task.state == DownloadState.done
                  ? Icons.download_done_rounded
                  : Icons.download_rounded,
              size: 42,
              iconSize: 21,
              iconColor: task != null && task.state == DownloadState.done
                  ? AppColors.accent
                  : AppColors.inkSecondary,
              tooltip: 'دانلود',
              onTap: onDownload,
            ),
          ],
        ],
      ),
    );
  }
}

/// کاور شبکه‌ای — تصویر ملودیفای با جایگزین حبابی تم در خطا/نبود تصویر.
class _RemoteArtwork extends StatelessWidget {
  const _RemoteArtwork({required this.image, required this.seed});

  final String image;
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (image.isEmpty) return GradientBlob(seed: seed % 997 + 3);
    return ClipOval(
      clipBehavior: Clip.antiAlias,
      child: Image.network(
        image,
        width: 54,
        height: 54,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => GradientBlob(seed: seed % 997 + 3),
      ),
    );
  }
}

// ----------------------------------------------------------------------
// برگه‌ی انتخاب کیفیت
// ----------------------------------------------------------------------

class _QualitySheet extends StatelessWidget {
  const _QualitySheet({required this.track, required this.onPick});

  final MelodifyTrack track;
  final void Function(MelodifyFile file) onPick;

  static String _sizeLabel(int bytes) {
    if (bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} مگابایت';
    }
    return '${(bytes / 1024).round()} کیلوبایت';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.backgroundGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 42,
              height: 4.5,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.inkSecondary.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Text(
              'دانلود «${track.title}»',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            for (final file in track.files)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: NeuCard(
                  style: NeuStyle.raised,
                  radius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onPick(file),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.music_note_rounded,
                          size: 20,
                          color: Color(0xFF8E5BFF),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'کیفیت ${file.quality.isEmpty ? 'استاندارد' : file.quality}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const Spacer(),
                        if (_sizeLabel(file.sizeBytes).isNotEmpty)
                          Text(
                            _sizeLabel(file.sizeBytes),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.download_rounded,
                          size: 20,
                          color: AppColors.accent,
                        ),
                      ],
                    ),
                  ),
                ),
                ),
            const SizedBox(height: 4),
            const Text(
              'بعد از دانلود، آهنگ خودکار به پوشه‌ی Music/Yona و کتابخانه اضافه می‌شود.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------
// پنل ورود (شماره → کد پیامکی)
// ----------------------------------------------------------------------

class _LoginPanel extends StatefulWidget {
  const _LoginPanel({required this.api, required this.onDone});

  final MelodifyApi api;
  final VoidCallback onDone;

  @override
  State<_LoginPanel> createState() => _LoginPanelState();
}

class _LoginPanelState extends State<_LoginPanel> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();

  bool _waitingCode = false;
  bool _busy = false;
  int _countdown = 0;
  Timer? _timer;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _countdown = 120;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          t.cancel();
        }
      });
    });
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.requestSms(_phoneCtrl.text);
      if (!mounted) return;
      setState(() => _waitingCode = true);
      _startCountdown();
    } on MelodifyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ارسال کد ممکن نشد؛ دوباره تلاش کنید');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.verifyCode(_phoneCtrl.text, _codeCtrl.text);
      _timer?.cancel();
      if (!mounted) return;
      widget.onDone();
    } on MelodifyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ورود ممکن نشد؛ دوباره تلاش کنید');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (_countdown > 0 || _busy) return;
    try {
      await widget.api.requestSms(_phoneCtrl.text);
      if (!mounted) return;
      _startCountdown();
    } on MelodifyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'ارسال دوباره ممکن نشد');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // نشان ملودیفای — حباب بنفش با نت
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8E5BFF), Color(0xFF6E3AE0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8E5BFF).withValues(alpha: 0.35),
                    blurRadius: 26,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.music_note_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'ورود به ملودیفای',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _waitingCode
                  ? 'کد پیامکی‌شده را وارد کنید'
                  : 'با شماره‌ی موبایل وارد شوید؛ فقط یک بار —\nبرای همیشه در yona ذخیره می‌شود.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.7,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 320,
              child: Column(
                children: [
                  if (!_waitingCode) ...[
                    NeuCard(
                      style: NeuStyle.recessed,
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _sendCode(),
                        decoration: const InputDecoration(
                          hintText: '۰۹۱۲۳۴۵۶۷۸۹',
                          border: InputBorder.none,
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ActionBubble(
                      busy: _busy,
                      label: 'دریافت کد پیامکی',
                      onTap: _sendCode,
                    ),
                  ] else ...[
                    NeuCard(
                      style: NeuStyle.recessed,
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      child: TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        textInputAction: TextInputAction.done,
                        autofocus: true,
                        onSubmitted: (_) => _verify(),
                        decoration: const InputDecoration(
                          hintText: 'کد پیامکی',
                          border: InputBorder.none,
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 6,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: _resend,
                      child: Text(
                        _countdown > 0
                            ? 'ارسال دوباره کد تا $_countdown ثانیه'
                            : 'ارسال دوباره کد',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _countdown > 0
                              ? AppColors.inkSecondary
                              : const Color(0xFF8E5BFF),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ActionBubble(
                      busy: _busy,
                      label: 'ورود',
                      onTap: _verify,
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        _timer?.cancel();
                        setState(() {
                          _waitingCode = false;
                          _codeCtrl.clear();
                        });
                      },
                      child: const Text(
                        'ویرایش شماره',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                  if (_error != null && _error!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.accentDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دکمه‌ی اصلی پنل ورود — حباب بنفش ملودیفای.
class _ActionBubble extends StatelessWidget {
  const _ActionBubble({
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF8E5BFF), Color(0xFF6E3AE0)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8E5BFF).withValues(alpha: 0.4),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}
