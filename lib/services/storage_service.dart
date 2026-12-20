import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bookmark.dart';
import '../models/download_item.dart';
import '../models/history_entry.dart';

/// Persistence layer for bookmarks, history, downloads and settings.
///
/// Everything is stored as JSON strings in [SharedPreferences] on Android.
class StorageService {
  static const _kBookmarks = 'trae_browser.bookmarks.v1';
  static const _kHistory = 'trae_browser.history.v1';
  static const _kDownloads = 'trae_browser.downloads.v1';
  static const _kSearchEngine = 'trae_browser.settings.searchEngine';
  static const _kHomeUrl = 'trae_browser.settings.homeUrl';
  static const _kLocaleCode = 'trae_browser.settings.locale';

  Future<SharedPreferences>? _prefs;

  Future<SharedPreferences> get _instance =>
      _prefs ??= SharedPreferences.getInstance();

  List<T> _decode<T>(
    String? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return <T>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: true);
    } catch (_) {
      // Corrupted payload: start fresh rather than crashing the browser.
      return <T>[];
    }
  }

  String _encode<T>(List<T> items, Map<String, dynamic> Function(T) toJson) =>
      jsonEncode(items.map(toJson).toList());

  // ----- Bookmarks -----
  Future<List<Bookmark>> loadBookmarks() async =>
      _decode((await _instance).getString(_kBookmarks), Bookmark.fromJson);

  Future<void> saveBookmarks(List<Bookmark> items) async => (await _instance)
      .setString(_kBookmarks, _encode(items, (b) => b.toJson()));

  // ----- History -----
  Future<List<HistoryEntry>> loadHistory() async =>
      _decode((await _instance).getString(_kHistory), HistoryEntry.fromJson);

  Future<void> saveHistory(List<HistoryEntry> items) async =>
      (await _instance).setString(_kHistory, _encode(items, (e) => e.toJson()));

  // ----- Downloads -----
  Future<List<DownloadItem>> loadDownloads() async =>
      _decode((await _instance).getString(_kDownloads), DownloadItem.fromJson);

  Future<void> saveDownloads(List<DownloadItem> items) async =>
      (await _instance).setString(_kDownloads, _encode(items, (d) => d.toJson()));

  // ----- Settings -----
  Future<String?> loadSearchEngine() async =>
      (await _instance).getString(_kSearchEngine);

  Future<void> saveSearchEngine(String id) async =>
      (await _instance).setString(_kSearchEngine, id);

  Future<String?> loadHomeUrl() async => (await _instance).getString(_kHomeUrl);

  Future<void> saveHomeUrl(String url) async =>
      (await _instance).setString(_kHomeUrl, url);

  Future<String?> loadLocaleCode() async =>
      (await _instance).getString(_kLocaleCode);

  Future<void> saveLocaleCode(String code) async =>
      (await _instance).setString(_kLocaleCode, code);
}
