import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// A single browser tab.
///
/// Holds the tab's transient navigation state plus (while the tab is mounted)
/// a reference to its web view controller so the toolbar can drive it.
class BrowserTab {
  BrowserTab({
    required this.id,
    this.title = '新标签页',
    this.url = '',
    this.isIncognito = false,
    this.isLoading = false,
    this.progress = 0,
    this.canGoBack = false,
    this.canGoForward = false,
    this.lastError,
  });

  final String id;
  String title;
  String url;
  final bool isIncognito;
  bool isLoading;
  double progress;
  bool canGoBack;
  bool canGoForward;
  String? lastError;

  /// Set by the mounted [BrowserView] once the web view is created.
  InAppWebViewController? controller;

  bool get hasPage => url.isNotEmpty;
}
