import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';
import 'private_search_screen.dart';

/// Search engine / home page / language / privacy settings.
///
/// Also hosts the hidden gesture: tapping the duck icon three times unlocks the
/// private-search screen.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _homeController = TextEditingController();
  bool _initialised = false;

  // Triple-tap detection for the secret duck icon.
  static const Duration _tapWindow = Duration(milliseconds: 1200);
  int _duckTaps = 0;
  DateTime? _lastDuckTap;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _homeController.text = context.read<BrowserManager>().homeUrl;
      _initialised = true;
    }
  }

  @override
  void dispose() {
    _homeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BrowserManager>();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          _sectionHeader(theme, l10n.searchEngineSection),
          for (final engine in BrowserManager.searchEngines)
            ListTile(
              leading: engine.id == 'duckduckgo'
                  ? _duckTrigger(manager)
                  : const Icon(Icons.search, size: 20),
              title: Text(engine.label),
              trailing: manager.searchEngineId == engine.id
                  ? Icon(Icons.check, color: theme.colorScheme.primary)
                  : null,
              onTap: () => manager.setSearchEngine(engine.id),
            ),
          const Divider(),
          _sectionHeader(theme, l10n.homeSection),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _homeController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.homeAddress,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.home_outlined),
              ),
              onSubmitted: (value) => _saveHome(manager, value),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.save),
                onPressed: () => _saveHome(manager, _homeController.text),
              ),
            ),
          ),
          const Divider(),
          _sectionHeader(theme, l10n.languageSection),
          for (final option in _languageOptions)
            ListTile(
              title: Text(option.label(l10n)),
              trailing: manager.localeCode == option.code
                  ? Icon(Icons.check, color: theme.colorScheme.primary)
                  : null,
              onTap: () => _setLanguage(manager, option.code),
            ),
          const Divider(),
          _sectionHeader(theme, l10n.privacySection),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: Text(l10n.clearBrowsingData),
            subtitle: Text(l10n.clearBrowsingDataSubtitle),
            onTap: () => _confirmClear(context, manager),
          ),
          if (manager.privateSearchUnlocked)
            ListTile(
              leading: Icon(Icons.lock_outline,
                  color: theme.colorScheme.primary),
              title: Text(l10n.privateSearchTitle),
              subtitle: Text(l10n.privateSearchBanner),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PrivateSearchScreen()),
              ),
            ),
          const Divider(),
          _sectionHeader(theme, l10n.aboutSection),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.appTitle),
            subtitle: Text(l10n.aboutVersion),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// The DuckDuckGo mascot. Three quick taps reveal the private-search entry.
  Widget _duckTrigger(BrowserManager manager) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onDuckTap(manager),
      child: const SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: Text('🦆', style: TextStyle(fontSize: 22)),
        ),
      ),
    );
  }

  void _onDuckTap(BrowserManager manager) {
    final now = DateTime.now();
    if (_lastDuckTap == null || now.difference(_lastDuckTap!) > _tapWindow) {
      _duckTaps = 0;
    }
    _lastDuckTap = now;
    _duckTaps++;

    if (_duckTaps >= 3) {
      _duckTaps = 0;
      _lastDuckTap = null;
      if (!manager.privateSearchUnlocked) {
        manager.unlockPrivateSearch();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).privateSearchUnlocked)),
      );
    }
  }

  Future<void> _setLanguage(BrowserManager manager, String code) async {
    await manager.setLocaleCode(code);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).languageChanged)),
    );
  }

  Widget _sectionHeader(ThemeData theme, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          title,
          style: theme.textTheme.labelLarge
              ?.copyWith(color: theme.colorScheme.primary),
        ),
      );

  Future<void> _saveHome(BrowserManager manager, String value) async {
    await manager.setHomeUrl(value);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).homeSaved)),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    BrowserManager manager,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.clearBrowsingDataTitle),
        content: Text(l10n.clearBrowsingDataMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await manager.clearBrowsingData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).browsingDataCleared)),
        );
      }
    }
  }
}

/// A selectable UI language. [code] matches [BrowserManager.localeCode]
/// (or the "system" sentinel).
class _LanguageOption {
  const _LanguageOption(this.code, this.label);

  final String code;
  final String Function(AppLocalizations l10n) label;
}

const List<_LanguageOption> _languageOptions = [
  _LanguageOption(BrowserManager.systemLocaleCode,
      _systemLabel),
  _LanguageOption('en', _englishLabel),
  _LanguageOption('zh', _chineseLabel),
  _LanguageOption('es', _spanishLabel),
];

String _systemLabel(AppLocalizations l10n) => l10n.languageSystem;
String _englishLabel(AppLocalizations l10n) => l10n.languageEnglish;
String _chineseLabel(AppLocalizations l10n) => l10n.languageChinese;
String _spanishLabel(AppLocalizations l10n) => l10n.languageSpanish;
