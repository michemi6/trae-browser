import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../state/browser_manager.dart';
import '../widgets/empty_state.dart';

/// A dedicated Private Search screen, reachable from the Settings, the menu and
/// the drawer (a regular option, not a hidden one).
///
/// It is intentionally different from an Incognito tab: it always uses the
/// privacy engine, runs its own [InAppWebView] that is **not** attached to any
/// tab, and never writes to the app's browsing history or downloads list.
class PrivateSearchScreen extends StatefulWidget {
  const PrivateSearchScreen({super.key});

  @override
  State<PrivateSearchScreen> createState() => _PrivateSearchScreenState();
}

class _PrivateSearchScreenState extends State<PrivateSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  InAppWebViewController? _webController;
  String _currentUrl = '';
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String raw) {
    final manager = context.read<BrowserManager>();
    // Always use the dedicated privacy engine here, never the normal engine.
    final url =
        manager.resolveInput(raw, engine: BrowserManager.privacyEngine);
    if (url == null) return;
    FocusScope.of(context).unfocus();

    final controller = _webController;
    if (controller == null) {
      // The web view is created lazily on the first search.
      setState(() {
        _currentUrl = url;
        _isLoading = true;
      });
    } else {
      setState(() => _isLoading = true);
      controller.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privateSearchTitle)),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: theme.colorScheme.secondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.privateSearchBanner,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.go,
              keyboardType: TextInputType.text,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: l10n.privateSearchHint,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 2,
            child: _isLoading
                ? const LinearProgressIndicator(minHeight: 2)
                : null,
          ),
          Expanded(
            child: _currentUrl.isEmpty
                ? EmptyState(
                    icon: Icons.lock_outline,
                    message: l10n.privateSearchEmpty,
                  )
                : InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_currentUrl)),
                    initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      domStorageEnabled: true,
                      // A separate incognito store: nothing is persisted.
                      incognito: true,
                      useShouldOverrideUrlLoading: true,
                      mediaPlaybackRequiresUserGesture: false,
                      supportZoom: true,
                    ),
                    onWebViewCreated: (controller) =>
                        _webController = controller,
                    onLoadStart: (controller, url) {
                      if (url != null) _controller.text = url.toString();
                      if (mounted) setState(() => _isLoading = true);
                    },
                    onLoadStop: (controller, url) {
                      if (url != null) _controller.text = url.toString();
                      if (mounted) setState(() => _isLoading = false);
                    },
                    onReceivedError: (controller, request, error) {
                      if ((request.isForMainFrame ?? false) && mounted) {
                        setState(() => _isLoading = false);
                      }
                    },
                    shouldOverrideUrlLoading: (controller, action) async {
                      final uri = action.request.url;
                      if (uri == null) return NavigationActionPolicy.ALLOW;
                      final scheme = uri.scheme.toLowerCase();
                      const inAppSchemes = [
                        'http',
                        'https',
                        'file',
                        'about',
                        'data',
                      ];
                      if (inAppSchemes.contains(scheme)) {
                        return NavigationActionPolicy.ALLOW;
                      }
                      try {
                        await launchUrl(
                          Uri.parse(uri.toString()),
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (_) {
                        // No handler installed; ignore.
                      }
                      return NavigationActionPolicy.CANCEL;
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
