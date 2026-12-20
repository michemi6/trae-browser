import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';

/// Horizontally scrollable strip of open tabs plus a "new tab" button.
/// Works on both touch (Android) and pointer (PC) input.
class TabStrip extends StatelessWidget {
  const TabStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final tabs = manager.tabs;
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        itemCount: tabs.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          if (index == tabs.length) {
            return ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: Text(l10n.newTab),
              onPressed: () => manager.newTab(),
            );
          }
          final tab = tabs[index];
          final isActive = tab.id == manager.activeTabId;
          return InputChip(
            selected: isActive,
            showCheckmark: false,
            avatar: Icon(
              tab.isIncognito ? Icons.visibility_off : Icons.public,
              size: 16,
            ),
            label: SizedBox(
              width: 120,
              child: Text(
                tab.title.isEmpty ? l10n.newTab : tab.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            onPressed: () => manager.selectTab(tab.id),
            onDeleted: () => manager.closeTab(tab.id),
            deleteIcon: const Icon(Icons.close, size: 16),
          );
        },
      ),
    );
  }
}
