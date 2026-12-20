import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/browser_manager.dart';

/// Search engine / home page / privacy settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _homeController = TextEditingController();
  bool _initialised = false;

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

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          _sectionHeader(theme, '搜索引擎'),
          for (final engine in BrowserManager.searchEngines)
            ListTile(
              title: Text(engine.label),
              trailing: manager.searchEngineId == engine.id
                  ? Icon(Icons.check, color: theme.colorScheme.primary)
                  : null,
              onTap: () => manager.setSearchEngine(engine.id),
            ),
          const Divider(),
          _sectionHeader(theme, '主页'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _homeController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: '主页地址',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.home_outlined),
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
                label: const Text('保存'),
                onPressed: () => _saveHome(manager, _homeController.text),
              ),
            ),
          ),
          const Divider(),
          _sectionHeader(theme, '隐私'),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('清除浏览数据'),
            subtitle: const Text('清除历史记录、下载列表、Cookie 与缓存'),
            onTap: () => _confirmClear(context, manager),
          ),
          const Divider(),
          _sectionHeader(theme, '关于'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Trae Browser'),
            subtitle: Text('版本 1.0.0 · 基于 Flutter + InAppWebView'),
          ),
          const SizedBox(height: 24),
        ],
      ),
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
      const SnackBar(content: Text('已保存主页')),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    BrowserManager manager,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清除浏览数据'),
        content: const Text('将清除历史记录、下载列表、Cookie 与缓存，确定继续吗？'),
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
      await manager.clearBrowsingData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('浏览数据已清除')),
        );
      }
    }
  }
}
