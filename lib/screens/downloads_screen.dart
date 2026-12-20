import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.downloads),
        actions: [
          if (downloads.isNotEmpty)
            IconButton(
              tooltip: l10n.clearList,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => manager.clearDownloads(),
            ),
        ],
      ),
      body: downloads.isEmpty
          ? EmptyState(icon: Icons.download_outlined, message: l10n.noDownloads)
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
                  subtitle: _subtitle(context, l10n, item),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.status == DownloadStatus.completed)
                        IconButton(
                          tooltip: l10n.open,
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () => _open(context, l10n, item),
                        ),
                      IconButton(
                        tooltip: l10n.delete,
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

  Widget _subtitle(
    BuildContext context,
    AppLocalizations l10n,
    DownloadItem item,
  ) {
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
          item.error == null
              ? l10n.downloadFailed
              : l10n.downloadFailedWithError(item.error!),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        );
      case DownloadStatus.canceled:
        return Text(l10n.canceled);
      case DownloadStatus.completed:
        return Text(
          item.totalBytes > 0 ? formatBytes(item.totalBytes) : l10n.completed,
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

  Future<void> _open(
    BuildContext context,
    AppLocalizations l10n,
    DownloadItem item,
  ) async {
    final path = item.filePath;
    if (path == null || path.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await OpenFilex.open(path);
      if (result.type != ResultType.done) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.cannotOpenFile(result.message))),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.cannotOpenFile('$e'))),
      );
    }
  }
}
