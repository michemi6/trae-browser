import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/browser_manager.dart';
import '../utils/helpers.dart';
import '../widgets/empty_state.dart';

/// Browsing history grouped by day, newest first.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final entries = manager.history;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        actions: [
          if (entries.isNotEmpty)
            IconButton(
              tooltip: '清除全部',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClear(context, manager),
            ),
        ],
      ),
      body: entries.isEmpty
          ? const EmptyState(icon: Icons.history, message: '暂无历史记录')
          : ListView(
              children: [
                for (var i = 0; i < entries.length; i++)
                  ..._buildEntry(context, manager, theme, i),
              ],
            ),
    );
  }

  /// Emits a date header before the first entry of each day, then the entry.
  List<Widget> _buildEntry(
    BuildContext context,
    BrowserManager manager,
    ThemeData theme,
    int index,
  ) {
    final entry = manager.history[index];
    final widgets = <Widget>[];

    final isNewDay = index == 0 ||
        dayKey(manager.history[index - 1].visitedAt) != dayKey(entry.visitedAt);
    if (isNewDay) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            dayLabel(entry.visitedAt),
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
      );
    }

    widgets.add(
      ListTile(
        dense: true,
        leading: const Icon(Icons.public, size: 20),
        title: Text(
          entry.title.isEmpty ? entry.url : entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          entry.url,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(timeLabel(entry.visitedAt), style: theme.textTheme.bodySmall),
        onTap: () {
          Navigator.pop(context);
          manager.loadInActiveTab(entry.url);
        },
        onLongPress: () => manager.removeHistory(entry.id),
      ),
    );
    return widgets;
  }

  Future<void> _confirmClear(
    BuildContext context,
    BrowserManager manager,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清除历史记录'),
        content: const Text('确定要清除全部浏览历史吗？此操作无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('清除'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await manager.clearHistory();
    }
  }
}
