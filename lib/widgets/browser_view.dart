import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/browser_tab.dart';
import '../state/browser_manager.dart';
import 'start_page.dart';

/// Hosts the [InAppWebView] for a single tab and wires its events into the
/// [BrowserManager]. One instance is kept alive per tab (inside an IndexedStack)
/// so page state survives tab switches.
///
/// While the tab has no URL (a fresh tab, or the Home button when no home page
/// is configured) the in-app [StartPage] is shown on top instead of a web page.
class BrowserView extends StatefulWidget {
  const BrowserView({super.key, required this.tab});

  final BrowserTab tab;

  @override
  State<BrowserView> createState() => _BrowserViewState();
}

class _BrowserViewState extends State<BrowserView> {
  @override
  Widget build(BuildContext context) {
    final manager = context.read<BrowserManager>();
    final tabId = widget.tab.id;
    final showStartPage = widget.tab.url.isEmpty;
    final startUrl =
        showStartPage ? BrowserManager.newTabUrl : widget.tab.url;

    final webView = InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(startUrl)),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        domStorageEnabled: true,
        databaseEnabled: true,
        useShouldOverrideUrlLoading: true,
        useOnDownloadStart: true,
        // Private tabs use the engine's incognito store where supported
        // (Android / iOS); desktop falls back to not persisting history.
        incognito: widget.tab.isIncognito,
        mediaPlaybackRequiresUserGesture: false,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
        supportZoom: true,
        isInspectable: true,
      ),
      onWebViewCreated: (controller) =>
          manager.attachController(tabId, controller),
      onLoadStart: (controller, url) => manager.onLoadStart(tabId, url),
      onLoadStop: (controller, url) => manager.onLoadStop(tabId, url),
      onProgressChanged: (controller, progress) =>
          manager.onProgress(tabId, progress),
      onTitleChanged: (controller, title) =>
          manager.onTitleChanged(tabId, title ?? ''),
      onUpdateVisitedHistory: (controller, url, isReload) =>
          manager.onUrlChanged(tabId, url),
      onDownloadStartRequest: (controller, request) =>
          manager.onDownloadStart(request),
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame ?? false) {
          manager.onLoadError(tabId, error.description);
        }
      },
      shouldOverrideUrlLoading: (controller, action) async {
        final uri = action.request.url;
        if (uri == null) return NavigationActionPolicy.ALLOW;
        final scheme = uri.scheme.toLowerCase();
        const inAppSchemes = ['http', 'https', 'file', 'about', 'data'];
        if (inAppSchemes.contains(scheme)) {
          return NavigationActionPolicy.ALLOW;
        }
        // tel:, mailto:, intent:, market:, ... -> hand off to the OS.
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
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        webView,
        if (showStartPage)
          StartPage(onSearch: (query) => manager.navigate(query)),
      ],
    );
  }
}
