import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'native_service.dart';

/// وضعیت یک دانلود.
enum DownloadState { queued, running, done, error }

/// یک دانلود در صف/در حال اجرا — مدل سبک برای UI (حلقه‌ی پیشرفت و پیل دانلود).
class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.fileName,
    required this.label,
    this.state = DownloadState.queued,
    this.progress = 0,
    this.error,
  });

  final int id;
  final String url;
  final String fileName;

  /// نامی که به کاربر نشان می‌دهیم (مثلاً «نام آهنگ»).
  final String label;
  DownloadState state;

  /// ۰ تا ۱؛ وقتی حجم کل نامعلوم باشد ۱- است (نامعین).
  double progress;
  String? error;
}

/// مدیر دانلود سرویس‌های آنلاین (ملودیفای و سانگ‌سرا).
///
/// صف تک‌به‌تک: یک فایل در هر لحظه؛ هر فایل اول به حافظه‌ی موقت
/// می‌ریزد و بعد با کانال بومی به Music/Yona منتقل می‌شود تا بلافاصله
/// داخل کتابخانه‌ی خود yona پیدا شود. بعد از هر ذخیره‌ی موفق،
/// [onSaved] صدا زده می‌شود (در main به تازه‌سازی کتابخانه وصل است).
class DownloadsProvider extends ChangeNotifier {
  final List<DownloadTask> tasks = <DownloadTask>[];
  final List<_QueueItem> _queue = <_QueueItem>[];
  bool _running = false;
  final http.Client _client = http.Client();

  /// بعد از هر فایلِ موفق (مسیر نهایی).
  void Function(String savedPath)? onSaved;

  /// آیا این آدرس قبلاً دانلود/در صف است؟
  bool contains(String url) => tasks.any((t) => t.url == url);

  DownloadTask? taskForUrl(String url) {
    for (final t in tasks) {
      if (t.url == url) return t;
    }
    return null;
  }

  /// افزودن به صف دانلود.
  void enqueue({
    required String url,
    required String fileName,
    String? label,
    Map<String, String>? headers,
    String mime = 'audio/mpeg',
  }) {
    if (url.isEmpty || contains(url)) return;
    final task = DownloadTask(
      id: url.hashCode,
      url: url,
      fileName: fileName,
      label: label ?? fileName,
    );
    tasks.insert(0, task);
    _queue.add(_QueueItem(task: task, headers: headers, mime: mime));
    notifyListeners();
    unawaited(_runNext());
  }

  /// پاک کردن کارت‌های تمام‌شده/خطادار از فهرست.
  void clearFinished() {
    tasks.removeWhere(
      (t) => t.state == DownloadState.done || t.state == DownloadState.error,
    );
    notifyListeners();
  }

  Future<void> _runNext() async {
    if (_running) return;
    while (_queue.isNotEmpty) {
      final item = _queue.removeAt(0);
      _running = true;
      await _download(item);
      _running = false;
    }
  }

  Future<void> _download(_QueueItem item) async {
    final task = item.task;
    task.state = DownloadState.running;
    task.progress = 0;
    notifyListeners();

    File? temp;
    try {
      temp = File(
        '${(await getTemporaryDirectory()).path}/yona-dl-${task.id}.part',
      );
      final request = http.Request('GET', Uri.parse(task.url));
      request.headers.addAll(<String, String>{
        'User-Agent': 'Mozilla/5.0 (Linux; Android 14) yonaPlayer/1.0',
        if (item.headers != null) ...item.headers!,
      });
      final response = await _client.send(request);
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final total = response.contentLength ?? -1;
      final sink = temp.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            final p = (received / total).clamp(0.0, 1.0);
            // فقط برای تغییرهای محسوس UI را بیدار کن
            if ((p - task.progress).abs() >= 0.01 || p >= 1) {
              task.progress = p;
              notifyListeners();
            }
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      // انتقال به Music/Yona از طریق MediaStore
      final savedPath = await NativeService.saveToMusic(
        task.fileName,
        temp.path,
        mime: item.mime,
      );
      if (savedPath.isEmpty) {
        // اندروید بومی در دسترس نبود؛ فایل لااقل در حافظه‌ی موقت است.
        debugPrint('saveToMusic failed for ${task.fileName}');
        throw Exception('ذخیره در پوشه‌ی موزیک ممکن نشد');
      }
      task.progress = 1;
      task.state = DownloadState.done;
      notifyListeners();
      onSaved?.call(savedPath);
    } catch (e) {
      debugPrint('download ${task.fileName} failed: $e');
      task.error = 'دانلود ناموفق بود';
      task.state = DownloadState.error;
      notifyListeners();
    } finally {
      if (temp != null) {
        try {
          if (temp.existsSync()) temp.deleteSync();
        } catch (_) {}
      }
    }
  }
  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

class _QueueItem {
  _QueueItem({required this.task, this.headers, this.mime = 'audio/mpeg'});

  final DownloadTask task;
  final Map<String, String>? headers;
  final String mime;
}
