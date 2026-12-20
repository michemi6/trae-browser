import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';

/// The in-app start page shown on empty tabs.
///
/// It replaces loading a third-party search homepage (which is heavy and often
/// hangs inside a WebView) and makes the active search engine obvious and
/// switchable right from the page.
class StartPage extends StatefulWidget {
  const StartPage({super.key, required this.onSearch});

  /// Called with the raw query/URL the user typed.
  final ValueChanged<String> onSearch;

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSearch(text);
  }

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.travel_explore,
                      size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(l10n.appTitle, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: l10n.searchOrEnterUrl,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _submit,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.searchEngineSection,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final engine in BrowserManager.searchEngines)
                        ChoiceChip(
                          label: Text(engine.label),
                          selected: manager.searchEngineId == engine.id,
                          onSelected: (_) => manager.setSearchEngine(engine.id),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
