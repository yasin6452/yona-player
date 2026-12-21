import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../services/download_service.dart';
import '../widgets/downloads_pill.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/pressable.dart';

/// پسوندهای فایل موزیک که مدیر دانلود می‌پذیرد (آرشیوها نمی‌خواهیم —
/// کتابخانه فقط موزیک را می‌فهمد).
const Set<String> _downloadableExtensions = <String>{
  'mp3',
  'flac',
  'wav',
  'm4a',
  'aac',
  'ogg',
  'opus',
  'wma',
};

/// پورتال وبِ یک سرویس آنلاین (سانگ‌سرا).
///
/// سایت داخل خود اپ باز می‌شود؛ کوکی‌ها و localStorage مرورگرِ WebView
/// بین اجراها می‌مانند، پس یک بار وارد شوید برای همیشه وارد می‌مانید.
/// هر فایل موزیکی که در سایت دانلود کنید شکار می‌شود، به مدیر دانلود
/// yona می‌رود و بعد از اتمام خودکار به پوشه‌ی Music/Yona و کتابخانه
/// اضافه می‌شود.
class SourcePortalScreen extends StatefulWidget {
  const SourcePortalScreen({
    super.key,
    required this.title,
    required this.homeUrl,
    this.accentColor = const Color(0xFF27B5A6),
    this.emojiIcon = Icons.graphic_eq_rounded,
  });

  static Route<void> route({
    required String title,
    required String homeUrl,
    Color accentColor = const Color(0xFF27B5A6),
    IconData emojiIcon = Icons.graphic_eq_rounded,
  }) =>
      MaterialPageRoute<void>(
        builder: (_) => SourcePortalScreen(
          title: title,
          homeUrl: homeUrl,
          accentColor: accentColor,
          emojiIcon: emojiIcon,
        ),
      );

  /// نام فارسی سرویس (مثلاً «سانگ‌سرا»).
  final String title;

  /// آدرس شروع (مثلاً https://songsara.net).
  final String homeUrl;

  /// رنگ سازمانی سرویس — هدر با همین رنگ زنده می‌شود.
  final Color accentColor;

  /// آیکن سرویس.
  final IconData emojiIcon;

  @override
  State<SourcePortalScreen> createState() => _SourcePortalScreenState();
}

class _SourcePortalScreenState extends State<SourcePortalScreen> {
  InAppWebViewController? _controller;
  double _progress = 0;
  bool _loading = true;
  String? _pageError;
  String _currentUrl = '';

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.homeUrl;
  }

  // ------------------------------------------------------- شکار دانلود

  Future<void> _handleDownload(DownloadStartRequest request) async {
    final url = request.url.toString();

    if (url.startsWith('blob:') || url.startsWith('data:')) {
      _toast('این لینک به‌صورت مستقیم قابل دانلود نیست');
      return;
    }

    // نام فایل: از سراغ سایت یا از خود آدرس
    var fileName = request.suggestedFilename ?? '';
    if (fileName.isEmpty) {
      try {
        final path = Uri.parse(url).path;
        fileName = path.split('/').last;
        fileName = Uri.decodeComponent(fileName);
      } catch (_) {}
    }
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (!_downloadableExtensions.contains(ext)) {
      _toast('فقط فایل‌های موزیک (mp3، flac و…) دانلود می‌شوند');
      return;
    }

    // کوکی‌های ورود را به درخواست دانلود هم‌راه می‌کنیم
    String? cookieHeader;
    try {
      final cookies = await CookieManager.instance().getCookies(url: request.url);
      if (cookies.isNotEmpty) {
        cookieHeader = cookies.map((c) => '${c.name}=${c.value}').join('; ');
      }
    } catch (_) {}

    var mime = request.mimeType ?? '';
    if (mime.isEmpty) {
      mime = switch (ext) {
        'flac' => 'audio/flac',
        'wav' => 'audio/wav',
        'm4a' => 'audio/mp4',
        'ogg' || 'opus' => 'audio/ogg',
        'wma' => 'audio/x-ms-wma',
        _ => 'audio/mpeg',
      };
    }

    if (!mounted) return;
    if (fileName.isEmpty) fileName = 'yona-download.$ext';
    context.read<DownloadsProvider>().enqueue(
          url: url,
          fileName: fileName,
          label: fileName,
          headers: <String, String>{
            if (cookieHeader != null) 'Cookie': cookieHeader,
            if (request.userAgent?.isNotEmpty == true)
              'User-Agent': request.userAgent!,
          },
          mime: mime,
        );
    _toast('«$fileName» به صف دانلود اضافه شد');
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _clearLogin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'پاک کردن ورود به ${widget.title}؟',
          style: const TextStyle(fontSize: 15, color: AppColors.ink),
        ),
        content: const Text(
          'کوکی‌های ورود پاک می‌شوند و بار بعدی باید دوباره وارد شوید.',
          style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'انصراف',
              style: TextStyle(color: AppColors.inkSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'پاک کن',
              style: TextStyle(color: widget.accentColor),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      // در flutter_inappwebview 6.1 حذف کوکی به «آدرس» نیاز دارد؛
      // برای اطمینان، هر سه ریشه‌ی دامنه‌ی همین سرویس پاک می‌شوند.
      final host =
          Uri.parse(widget.homeUrl).host.replaceFirst(RegExp(r'^www\.'), '');
      final roots = <WebUri>{WebUri(widget.homeUrl)};
      if (host.isNotEmpty) {
        roots.add(WebUri('https://$host'));
        roots.add(WebUri('https://www.$host'));
      }
      for (final url in roots) {
        await CookieManager.instance().deleteCookies(url: url);
      }
    } catch (_) {}
    // بعضی سرویس‌ها نشست ورود را در localStorage/sessionStorage نگه
    // می‌دارند؛ آن‌ها هم پاک شوند تا «خروج» واقعاً خروج باشد.
    try {
      await _controller?.evaluateJavascript(source: '''
        try {
          localStorage.clear();
          sessionStorage.clear();
        } catch (e) {}
      ''');
    } catch (_) {}
    _toast('خروج انجام شد');
    await _controller?.loadUrl(
      urlRequest: URLRequest(url: WebUri(widget.homeUrl)),
    );
  }

  // ---------------------------------------------------------------- ساخت

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 6),
              _buildHeader(),
              // نوار پیشرفت بارگذاری صفحه
              if (_loading)
                ClipRRect(
                  child: LinearProgressIndicator(
                    value: _progress > 0 ? _progress : null,
                    minHeight: 2.6,
                    color: widget.accentColor,
                    backgroundColor: AppColors.surfaceAlt,
                  ),
                ),
              Expanded(child: _buildBody()),
              const DownloadsPill(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
              gradient: LinearGradient(
                colors: [
                  widget.accentColor,
                  widget.accentColor.withValues(alpha: 0.75),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.accentColor.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Icon(widget.emojiIcon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _hostOf(_currentUrl),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          NeuButton(
            icon: Icons.refresh_rounded,
            size: 42,
            iconSize: 21,
            tooltip: 'تازه‌سازی',
            iconColor: AppColors.inkSecondary,
            onTap: () {
              _controller?.reload();
            },
          ),
          const SizedBox(width: 8),
          NeuCard(
            style: NeuStyle.recessed,
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: PressableScale(
              squash: 0.06,
              onTap: _clearLogin,
              child: Row(
                children: [
                  Icon(
                    Icons.logout_rounded,
                    size: 15,
                    color: widget.accentColor,
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'خروج',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _hostOf(String url) {
    try {
      return Uri.parse(url).host;
    } catch (_) {
      return '';
    }
  }

  Widget _buildBody() {
    if (_pageError != null) {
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
                _pageError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 18),
              NeuButton(
                icon: Icons.refresh_rounded,
                size: 52,
                iconSize: 24,
                onTap: () {
                  setState(() => _pageError = null);
                  _controller?.loadUrl(
                    urlRequest: URLRequest(url: WebUri(widget.homeUrl)),
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.homeUrl)),
          initialSettings: InAppWebViewSettings(
            javaScriptEnabled: true,
            domStorageEnabled: true,
            // ورود ماندگار: نه ناشناس، کوکی‌ها بین اجراها می‌مانند
            incognito: false,
            thirdPartyCookiesEnabled: true,
            useHybridComposition: true,
            transparentBackground: true,
          ),
          onWebViewCreated: (controller) => _controller = controller,
          onLoadStart: (controller, url) {
            setState(() {
              _loading = true;
              _progress = 0;
              if (url != null) _currentUrl = url.toString();
            });
          },
          onLoadStop: (controller, url) {
            setState(() {
              _loading = false;
              _progress = 1;
              if (url != null) _currentUrl = url.toString();
            });
          },
          onProgressChanged: (controller, progress) {
            setState(() => _progress = progress / 100);
          },
          onUpdateVisitedHistory: (controller, url, androidIsReload) {
            if (url != null) {
              setState(() => _currentUrl = url.toString());
            }
          },
          onReceivedError: (controller, request, error) {
            if (request.isForMainFrame == true && _pageError == null) {
              setState(() {
                _pageError = 'بارگذاری نشد — اتصال اینترنت یا سایت را چک کنید';
                _loading = false;
              });
            }
          },
          onDownloadStartRequest: (controller, request) =>
              unawaited(_handleDownload(request)),
        ),
        if (_loading && _progress <= 0)
          const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
