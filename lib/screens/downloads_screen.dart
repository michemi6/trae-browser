import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/download_item.dart';
import '../state/browser_manager.dart';
import '../utils/helpers.dart';
import '../widgets/empty_state.dart';

/// Download manager: shows progress and lets the user open or remove files.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final downloads = manager.downloads;

    return Scaffold(
      appBar: AppBar(
        title: const Text('下载内容'),
        actions: [
          if (downloads.isNotEmpty)
            IconButton(
              tooltip: '清除列表',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => manager.clearDownloads(),
            ),
        ],
      ),
      body: downloads.isEmpty
          ? const EmptyState(icon: Icons.download_outlined, message: '暂无下载')
          : ListView.separated(
              itemCount: downloads.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = downloads[index];
                return ListTile(
                  leading: Icon(_iconFor(item)),
                  title: Text(
                    item.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: _subtitle(context, item),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.status == DownloadStatus.completed)
                        IconButton(
                          tooltip: '打开',
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () => _open(context, item),
                        ),
                      IconButton(
                        tooltip: '删除',
                        icon: const Icon(Icons.close),
                        onPressed: () => manager.removeDownload(item.id),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _subtitle(BuildContext context, DownloadItem item) {
    switch (item.status) {
      case DownloadStatus.running:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: item.totalBytes > 0 ? item.progress : null,
              minHeight: 3,
            ),
            const SizedBox(height: 4),
            Text(
              item.totalBytes > 0
                  ? '${formatBytes(item.receivedBytes)} / ${formatBytes(item.totalBytes)}'
                  : formatBytes(item.receivedBytes),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      case DownloadStatus.failed:
        return Text(
          '下载失败${item.error == null ? '' : '：${item.error}'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        );
      case DownloadStatus.canceled:
        return const Text('已取消');
      case DownloadStatus.completed:
        return Text(
          item.totalBytes > 0 ? formatBytes(item.totalBytes) : '已完成',
          style: Theme.of(context).textTheme.bodySmall,
        );
    }
  }

  IconData _iconFor(DownloadItem item) {
    switch (item.status) {
      case DownloadStatus.failed:
        return Icons.error_outline;
      case DownloadStatus.canceled:
        return Icons.cancel_outlined;
      case DownloadStatus.running:
        return Icons.downloading;
      case DownloadStatus.completed:
        final mime = item.mimeType ?? '';
        if (mime.startsWith('image/')) return Icons.image_outlined;
        if (mime.startsWith('video/')) return Icons.movie_outlined;
        if (mime.startsWith('audio/')) return Icons.music_note_outlined;
        if (mime.contains('pdf')) return Icons.picture_as_pdf_outlined;
        return Icons.insert_drive_file_outlined;
    }
  }

  Future<void> _open(BuildContext context, DownloadItem item) async {
    final path = item.filePath;
    if (path == null || path.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await OpenFilex.open(path);
      if (result.type != ResultType.done) {
        messenger.showSnackBar(
          SnackBar(content: Text('无法打开该文件：${result.message}')),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('无法打开该文件：$e')),
      );
    }
  }
}
