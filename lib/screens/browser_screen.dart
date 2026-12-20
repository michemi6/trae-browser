import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';
import '../widgets/browser_view.dart';
import '../widgets/tab_strip.dart';
import '../widgets/url_bar.dart';
import 'bookmarks_screen.dart';
import 'downloads_screen.dart';
import 'history_screen.dart';
import 'private_search_screen.dart';
import 'settings_screen.dart';

/// The main browser window: app bar with URL field, tab strip, one web view per
/// tab, and a bottom toolbar with navigation controls.
class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final tab = manager.activeTab;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final handled = await manager.handleSystemBack();
        if (!handled && context.mounted) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          titleSpacing: 0,
          title: UrlBar(
            url: tab?.url ?? '',
            onSubmitted: manager.navigate,
          ),
          actions: [
            IconButton(
              tooltip: l10n.addBookmark,
              icon: Icon(
                (tab != null && tab.url.isNotEmpty && manager.isBookmarked(tab.url))
                    ? Icons.star
                    : Icons.star_border,
              ),
              onPressed: (tab == null || tab.url.isEmpty)
                  ? null
                  : () => manager.toggleBookmark(tab.title, tab.url),
            ),
            IconButton(
              tooltip: l10n.menu,
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showOverflowSheet(manager),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(44),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 2,
                  child: (tab?.isLoading ?? false)
                      ? LinearProgressIndicator(
                          value: (tab!.progress <= 0) ? null : tab.progress,
                          minHeight: 2,
                        )
                      : null,
                ),
                const TabStrip(),
              ],
            ),
          ),
        ),
        drawer: _AppDrawer(onOpen: _push),
        body: Column(
          children: [
            if (tab?.isIncognito ?? false)
              Container(
                width: double.infinity,
                color: theme.colorScheme.secondaryContainer,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.visibility_off, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.incognitoBanner,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: manager.activeIndex,
                children: [
                  for (final t in manager.tabs)
                    BrowserView(key: ValueKey(t.id), tab: t),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: Material(
          elevation: 8,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 52,
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.back,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: (tab?.canGoBack ?? false)
                        ? () => manager.goBack()
                        : null,
                  ),
                  IconButton(
                    tooltip: l10n.forward,
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: (tab?.canGoForward ?? false)
                        ? () => manager.goForward()
                        : null,
                  ),
                  IconButton(
                    tooltip: l10n.home,
                    icon: const Icon(Icons.home_outlined),
                    onPressed: () => manager.goHome(),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: (tab?.isLoading ?? false) ? l10n.stop : l10n.refresh,
                    icon: Icon(
                      (tab?.isLoading ?? false) ? Icons.close : Icons.refresh,
                    ),
                    onPressed: (tab?.isLoading ?? false)
                        ? () => manager.stopLoading()
                        : () => manager.reload(),
                  ),
                  IconButton(
                    tooltip: l10n.newTab,
                    icon: const Icon(Icons.add_box_outlined),
                    onPressed: () => manager.newTab(),
                  ),
                  IconButton(
                    tooltip: l10n.moreActions,
                    icon: const Icon(Icons.more_horiz),
                    onPressed: () => _showOverflowSheet(manager),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showOverflowSheet(BrowserManager manager) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: Text(l10n.newIncognitoTab),
              onTap: () {
                Navigator.pop(sheetContext);
                manager.newTab(incognito: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(l10n.privateSearchTitle),
              onTap: () {
                Navigator.pop(sheetContext);
                _push(const PrivateSearchScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_border),
              title: Text(l10n.bookmarks),
              onTap: () {
                Navigator.pop(sheetContext);
                _push(const BookmarksScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(l10n.history),
              onTap: () {
                Navigator.pop(sheetContext);
                _push(const HistoryScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.downloads),
              onTap: () {
                Navigator.pop(sheetContext);
                _push(const DownloadsScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settings),
              onTap: () {
                Navigator.pop(sheetContext);
                _push(const SettingsScreen());
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.tab_unselected_outlined),
              title: Text(l10n.closeAllTabs),
              onTap: () {
                Navigator.pop(sheetContext);
                manager.closeAllTabs();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Slide-out navigation drawer with quick actions and shortcuts.
class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.onOpen});

  final void Function(Widget screen) onOpen;

  @override
  Widget build(BuildContext context) {
    final manager = context.read<BrowserManager>();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: theme.colorScheme.primaryContainer),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.travel_explore,
                    size: 36, color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(height: 8),
                Text(
                  l10n.appTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(l10n.newTab),
            onTap: () {
              Navigator.pop(context);
              manager.newTab();
            },
          ),
          ListTile(
            leading: const Icon(Icons.visibility_off_outlined),
            title: Text(l10n.newIncognitoTab),
            onTap: () {
              Navigator.pop(context);
              manager.newTab(incognito: true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l10n.privateSearchTitle),
            onTap: () {
              Navigator.pop(context);
              onOpen(const PrivateSearchScreen());
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.star_border),
            title: Text(l10n.bookmarks),
            onTap: () {
              Navigator.pop(context);
              onOpen(const BookmarksScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(l10n.history),
            onTap: () {
              Navigator.pop(context);
              onOpen(const HistoryScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: Text(l10n.downloads),
            onTap: () {
              Navigator.pop(context);
              onOpen(const DownloadsScreen());
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(l10n.settings),
            onTap: () {
              Navigator.pop(context);
              onOpen(const SettingsScreen());
            },
          ),
        ],
      ),
    );
  }
}
