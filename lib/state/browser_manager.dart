import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../models/bookmark.dart';
import '../models/browser_tab.dart';
import '../models/download_item.dart';
import '../models/history_entry.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../utils/helpers.dart';

/// A supported search engine: display [label] + URL [queryPrefix].
class SearchEngine {
  const SearchEngine(this.id, this.label, this.queryPrefix);

  final String id;
  final String label;
  final String queryPrefix;
}

/// Central application state: open tabs, navigation, bookmarks, history,
/// downloads and settings. Exposed to the widget tree through `provider`.
class BrowserManager extends ChangeNotifier {
  BrowserManager(this._storage, this._downloader);

  final StorageService _storage;
  final DownloadService _downloader;

  /// Default engine is a privacy-focused search engine (DuckDuckGo). The
  /// `lite` endpoint is used because it is a lightweight, server-rendered page
  /// that loads reliably inside a WebView (the JS-heavy homepage often hangs).
  static const List<SearchEngine> searchEngines = [
    SearchEngine(
        'duckduckgo', 'DuckDuckGo', 'https://lite.duckduckgo.com/lite/?q='),
    SearchEngine('mojeek', 'Mojeek', 'https://www.mojeek.com/search?q='),
    SearchEngine('google', 'Google', 'https://www.google.com/search?q='),
    SearchEngine('bing', 'Bing', 'https://www.bing.com/search?q='),
    SearchEngine('baidu', '百度', 'https://www.baidu.com/s?wd='),
  ];

  /// The engine always used by Private Search mode, independent of the engine
  /// chosen for normal browsing.
  static const SearchEngine privacyEngine = SearchEngine(
      'duckduckgo_private', 'DuckDuckGo', 'https://lite.duckduckgo.com/lite/?q=');

  /// Placeholder URL loaded for an empty tab; loading it reveals the in-app
  /// start page instead of a web page.
  static const String newTabUrl = 'about:blank';

  /// An empty home means "use the built-in start page".
  static const String defaultHomeUrl = '';

  /// Sentinel value meaning "follow the device language".
  static const String systemLocaleCode = 'system';

  static const int _maxHistory = 1000;

  final List<BrowserTab> _tabs = [];
  String? _activeTabId;

  List<Bookmark> _bookmarks = [];
  List<HistoryEntry> _history = [];
  final List<DownloadItem> _downloads = [];

  String _searchEngineId = 'duckduckgo';
  String _homeUrl = defaultHomeUrl;
  String _localeCode = systemLocaleCode;

  // ----- Read-only views -----
  List<BrowserTab> get tabs => List.unmodifiable(_tabs);
  List<Bookmark> get bookmarks => List.unmodifiable(_bookmarks);
  List<HistoryEntry> get history => List.unmodifiable(_history);
  List<DownloadItem> get downloads => List.unmodifiable(_downloads);
  String get homeUrl => _homeUrl;
  String get searchEngineId => _searchEngineId;
  String get localeCode => _localeCode;

  /// The [Locale] to force, or null to follow the device language.
  Locale? get locale =>
      _localeCode == systemLocaleCode ? null : Locale(_localeCode);

  SearchEngine get searchEngine => searchEngines.firstWhere(
        (e) => e.id == _searchEngineId,
        orElse: () => searchEngines.first,
      );

  String? get activeTabId => _activeTabId;

  BrowserTab? get activeTab => firstWhereOrNull(_tabs, (t) => t.id == _activeTabId);

  int get activeIndex {
    final index = _tabs.indexWhere((t) => t.id == _activeTabId);
    return index < 0 ? 0 : index;
  }

  /// Loads persisted data and opens the initial tab. Call once at startup.
  Future<void> init() async {
    _bookmarks = await _storage.loadBookmarks();
    _history = await _storage.loadHistory();
    _downloads.addAll(await _storage.loadDownloads());
    final storedEngine = await _storage.loadSearchEngine();
    _searchEngineId = searchEngines.any((e) => e.id == storedEngine)
        ? storedEngine!
        : searchEngines.first.id;
    _homeUrl = (await _storage.loadHomeUrl()) ?? defaultHomeUrl;
    _localeCode = (await _storage.loadLocaleCode()) ?? systemLocaleCode;
    newTab(notify: false);
    notifyListeners();
  }

  BrowserTab? _findTab(String id) => firstWhereOrNull(_tabs, (t) => t.id == id);

  // ---------------------------------------------------------------- Tabs ---

  BrowserTab newTab({
    String? url,
    bool incognito = false,
    bool activate = true,
    bool notify = true,
  }) {
    final tab = BrowserTab(id: newId(), isIncognito: incognito, url: url ?? '');
    _tabs.add(tab);
    if (activate) _activeTabId = tab.id;
    if (notify) notifyListeners();
    return tab;
  }

  void selectTab(String id) {
    if (_activeTabId == id) return;
    _activeTabId = id;
    notifyListeners();
  }

  void closeTab(String id) {
    final index = _tabs.indexWhere((t) => t.id == id);
    if (index < 0) return;

    final removed = _tabs.removeAt(index);
    removed.controller = null;

    if (_tabs.isEmpty) {
      newTab(notify: false);
    } else if (_activeTabId == id) {
      final next = index < _tabs.length ? index : _tabs.length - 1;
      _activeTabId = _tabs[next].id;
    }
    notifyListeners();
  }

  void closeAllTabs() {
    for (final tab in _tabs) {
      tab.controller = null;
    }
    _tabs.clear();
    newTab(notify: false);
    notifyListeners();
  }

  // ----------------------------------------------------------- Web view ----

  /// Called by a mounted [BrowserView] once its controller exists.
  void attachController(String tabId, InAppWebViewController controller) {
    _findTab(tabId)?.controller = controller;
  }

  void onLoadStart(String tabId, WebUri? url) {
    final tab = _findTab(tabId);
    if (tab == null) return;
    tab.isLoading = true;
    tab.progress = 0;
    tab.lastError = null;
    if (url != null && !_isBlank(url.toString())) tab.url = url.toString();
    notifyListeners();
  }

  Future<void> onLoadStop(String tabId, WebUri? url) async {
    final tab = _findTab(tabId);
    if (tab == null) return;
    tab.isLoading = false;
    tab.progress = 1;
    final raw = url?.toString() ?? '';
    if (raw.isNotEmpty && !_isBlank(raw)) tab.url = raw;
    await _refreshNav(tab);

    final title = await tab.controller?.getTitle();
    if (title != null && title.isNotEmpty && !_isBlank(tab.url)) {
      tab.title = title;
    } else if (url != null && url.host.isNotEmpty && !_isBlank(raw)) {
      tab.title = url.host;
    }

    if (!tab.isIncognito && raw.isNotEmpty && !_isBlank(raw) && _isWebUrl(tab.url)) {
      await _recordHistory(tab.title, tab.url);
    }
    notifyListeners();
  }

  void onProgress(String tabId, int progress) {
    final tab = _findTab(tabId);
    if (tab == null) return;
    tab.progress = (progress / 100).clamp(0.0, 1.0);
    notifyListeners();
  }

  void onTitleChanged(String tabId, String title) {
    final tab = _findTab(tabId);
    if (tab == null || title.isEmpty) return;
    tab.title = title;
    notifyListeners();
  }

  void onUrlChanged(String tabId, WebUri? url) {
    final tab = _findTab(tabId);
    if (tab == null || url == null) return;
    final value = url.toString();
    if (_isBlank(value)) return;
    tab.url = value;
    notifyListeners();
  }

  void onLoadError(String tabId, String description) {
    final tab = _findTab(tabId);
    if (tab == null) return;
    tab.isLoading = false;
    tab.lastError = description;
    notifyListeners();
  }

  // ------------------------------------------------------- Navigation ------

  /// Resolves user input (URL or search query) and loads it in the active tab.
  Future<void> navigate(String input) async {
    final url = resolveInput(input);
    if (url == null) return;
    await loadInActiveTab(url);
  }

  Future<void> loadInActiveTab(String url) async {
    final tab = activeTab;
    if (tab == null) return;
    tab.url = url;
    tab.isLoading = true;
    tab.lastError = null;
    notifyListeners();
    await tab.controller?.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
  }

  Future<void> openUrlInNewTab(String url, {bool incognito = false}) async {
    newTab(url: url, incognito: incognito);
  }

  /// Returns to the start page, or to the user's home URL when one is set.
  Future<void> goHome() async {
    final tab = activeTab;
    if (tab == null) return;
    if (_homeUrl.isEmpty) {
      // Empty home -> show the built-in start page.
      tab
        ..url = ''
        ..isLoading = false
        ..progress = 0
        ..lastError = null
        ..canGoBack = false
        ..canGoForward = false;
      notifyListeners();
      await tab.controller
          ?.loadUrl(urlRequest: URLRequest(url: WebUri(newTabUrl)));
      return;
    }
    await loadInActiveTab(_homeUrl);
  }

  Future<void> goBack() => _traverse(back: true);
  Future<void> goForward() => _traverse(back: false);

  Future<void> _traverse({required bool back}) async {
    final tab = activeTab;
    final controller = tab?.controller;
    if (tab == null || controller == null) return;
    if (back) {
      if (await controller.canGoBack()) await controller.goBack();
    } else {
      if (await controller.canGoForward()) await controller.goForward();
    }
    await _refreshNav(tab);
    notifyListeners();
  }

  Future<void> reload() async {
    final controller = activeTab?.controller;
    if (controller == null) return;
    await controller.reload();
  }

  Future<void> stopLoading() async {
    final controller = activeTab?.controller;
    if (controller == null) return;
    await controller.stopLoading();
  }

  /// Handles the system back button. Returns true when the web view consumed it.
  Future<bool> handleSystemBack() async {
    final tab = activeTab;
    final controller = tab?.controller;
    if (tab == null || controller == null) return false;
    if (await controller.canGoBack()) {
      await controller.goBack();
      await _refreshNav(tab);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> _refreshNav(BrowserTab tab) async {
    final controller = tab.controller;
    if (controller == null) return;
    tab.canGoBack = await controller.canGoBack();
    tab.canGoForward = await controller.canGoForward();
  }

  /// Turns raw input into a URL: passes through real URLs, otherwise searches
  /// with [engine] (defaults to the active engine). Shared with Private Search.
  String? resolveInput(String raw, {SearchEngine? engine}) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final lower = text.toLowerCase();
    const schemes = ['http://', 'https://', 'file://', 'about:', 'data:', 'ftp://'];
    if (schemes.any(lower.startsWith)) return text;

    if (RegExp(r'^localhost(:\d+)?(/\S*)?$').hasMatch(lower)) {
      return 'http://$text';
    }
    // Domain-like input: a dot, no whitespace, e.g. `example.com/a?b=1`.
    if (!text.contains(' ') && RegExp(r'^[^\s]+\.[^\s]+$').hasMatch(text)) {
      return 'https://$text';
    }
    final query = Uri.encodeComponent(text);
    return '${(engine ?? searchEngine).queryPrefix}$query';
  }

  bool _isBlank(String url) =>
      url.isEmpty || url == newTabUrl || url == 'about:blank';

  bool _isWebUrl(String url) =>
      url.startsWith('http://') || url.startsWith('https://');

  // ---------------------------------------------------------- History ------

  Future<void> _recordHistory(String title, String url) async {
    final now = DateTime.now();
    if (_history.isNotEmpty && _history.first.url == url) {
      // Re-visiting the same page replaces the previous entry.
      _history.first
        ..title = title.isEmpty ? url : title
        ..visitedAt = now;
    } else {
      _history.insert(
        0,
        HistoryEntry(
          id: newId(),
          title: title.isEmpty ? url : title,
          url: url,
          visitedAt: now,
        ),
      );
    }
    if (_history.length > _maxHistory) {
      _history.removeRange(_maxHistory, _history.length);
    }
    await _storage.saveHistory(_history);
  }

  Future<void> removeHistory(String id) async {
    _history.removeWhere((e) => e.id == id);
    await _storage.saveHistory(_history);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _storage.saveHistory(_history);
    notifyListeners();
  }

  // -------------------------------------------------------- Bookmarks ------

  bool isBookmarked(String url) => _bookmarks.any((b) => b.url == url);

  Future<void> toggleBookmark(String title, String url) async {
    if (url.isEmpty) return;
    if (isBookmarked(url)) {
      _bookmarks.removeWhere((b) => b.url == url);
    } else {
      _bookmarks.insert(
        0,
        Bookmark(
          id: newId(),
          title: title.isEmpty ? url : title,
          url: url,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _storage.saveBookmarks(_bookmarks);
    notifyListeners();
  }

  Future<void> removeBookmark(String id) async {
    _bookmarks.removeWhere((b) => b.id == id);
    await _storage.saveBookmarks(_bookmarks);
    notifyListeners();
  }

  // -------------------------------------------------------- Downloads ------

  Future<void> onDownloadStart(DownloadStartRequest request) async {
    final url = request.url.toString();
    final fileName = (request.suggestedFilename?.isNotEmpty ?? false)
        ? request.suggestedFilename!
        : fileNameFromUrl(url);

    final item = DownloadItem(
      id: newId(),
      url: url,
      fileName: fileName,
      mimeType: request.mimeType,
      totalBytes: request.contentLength > 0 ? request.contentLength : 0,
      createdAt: DateTime.now(),
    );
    _downloads.insert(0, item);
    notifyListeners();

    try {
      final file = await _downloader.download(
        url: url,
        fileName: fileName,
        userAgent: request.userAgent,
        onProgress: (received, total) {
          item.receivedBytes = received;
          if (total != null && total > 0) item.totalBytes = total;
          notifyListeners();
        },
      );
      item
        ..filePath = file.path
        ..status = DownloadStatus.completed;
    } catch (e) {
      item
        ..status = DownloadStatus.failed
        ..error = '$e';
    }
    await _storage.saveDownloads(_downloads);
    notifyListeners();
  }

  Future<void> removeDownload(String id) async {
    _downloads.removeWhere((d) => d.id == id);
    await _storage.saveDownloads(_downloads);
    notifyListeners();
  }

  Future<void> clearDownloads() async {
    _downloads.clear();
    await _storage.saveDownloads(_downloads);
    notifyListeners();
  }

  // --------------------------------------------------------- Settings ------

  Future<void> setSearchEngine(String id) async {
    _searchEngineId = id;
    await _storage.saveSearchEngine(id);
    notifyListeners();
  }

  Future<void> setHomeUrl(String url) async {
    _homeUrl = url.trim().isEmpty ? defaultHomeUrl : url.trim();
    await _storage.saveHomeUrl(_homeUrl);
    notifyListeners();
  }

  /// Sets the UI language. Use [systemLocaleCode] to follow the device.
  Future<void> setLocaleCode(String code) async {
    _localeCode = code;
    await _storage.saveLocaleCode(code);
    notifyListeners();
  }

  /// Wipes cookies, cache, history and the downloads list.
  Future<void> clearBrowsingData() async {
    _history.clear();
    _downloads.clear();
    await _storage.saveHistory(_history);
    await _storage.saveDownloads(_downloads);

    try {
      await CookieManager.instance().deleteAllCookies();
    } catch (_) {
      // Not supported on every platform; ignore.
    }
    for (final tab in _tabs) {
      try {
        await tab.controller?.clearCache();
      } catch (_) {
        // Ignore controllers that are not ready yet.
      }
    }
    notifyListeners();
  }
}
