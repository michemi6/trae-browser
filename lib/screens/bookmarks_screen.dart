import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';
import '../widgets/empty_state.dart';

/// List of saved bookmarks; tap to open in the active tab.
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final bookmarks = manager.bookmarks;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookmarks)),
      body: bookmarks.isEmpty
          ? EmptyState(icon: Icons.star_border, message: l10n.noBookmarks)
          : ListView.separated(
              itemCount: bookmarks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final bookmark = bookmarks[index];
                return ListTile(
                  leading: const Icon(Icons.star),
                  title: Text(
                    bookmark.title.isEmpty ? bookmark.url : bookmark.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    bookmark.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    manager.loadInActiveTab(bookmark.url);
                  },
                  trailing: IconButton(
                    tooltip: l10n.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => manager.removeBookmark(bookmark.id),
                  ),
                );
              },
            ),
    );
  }
}
