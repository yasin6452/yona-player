import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../services/download_service.dart';
import 'neu_card.dart';
import 'progress_ring.dart';

/// نوار شناور دانلود — آخرین وضعیت صف دانلود (ملودیفای و سانگ‌سرا).
///
/// وقتی هیچ دانلودی در جریان نیست خودش را پنهان می‌کند.
class DownloadsPill extends StatelessWidget {
  const DownloadsPill({super.key});

  @override
  Widget build(BuildContext context) {
    final downloads = context.watch<DownloadsProvider>();
    final active = downloads.tasks
        .where(
          (t) =>
              t.state == DownloadState.running ||
              t.state == DownloadState.queued,
        )
        .toList(growable: false);
    if (active.isEmpty) return const SizedBox.shrink();

    final t = active.first;
    final queuedCount = active.length - 1;
    final percent = t.progress > 0 ? '${(t.progress * 100).round()}٪' : '…';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: NeuCard(
        style: NeuStyle.recessed,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              height: 30,
              child: ProgressRing(
                size: 30,
                progress: t.progress <= 0 ? 0.03 : t.progress,
                stroke: 3,
                showTicks: false,
                showHand: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'در حال دانلود: ${t.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    queuedCount > 0
                        ? '$percent — $queuedCount فایل دیگر در صف'
                        : percent,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
