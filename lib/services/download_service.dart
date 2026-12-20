import 'dart:io';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Downloads remote files to the app's documents directory on Android.
///
/// Cookies from the web view are forwarded so authenticated downloads keep
/// working.
class DownloadService {
  /// Directory downloads are written to, created on first use.
  Future<Directory> downloadsDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'Downloads'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Streams [url] to disk, reporting progress through [onProgress].
  Future<File> download({
    required String url,
    required String fileName,
    String? userAgent,
    void Function(int received, int? total)? onProgress,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['User-Agent'] =
          userAgent ?? 'Mozilla/5.0 (compatible; TraeBrowser/1.0)';

      // Forward cookies so logged-in downloads are not rejected.
      try {
        final cookies =
            await CookieManager.instance().getCookies(url: WebUri(url));
        if (cookies.isNotEmpty) {
          request.headers['Cookie'] =
              cookies.map((c) => '${c.name}=${c.value}').join('; ');
        }
      } catch (_) {
        // Cookie lookup is best-effort only.
      }

      final response = await client.send(request);
      if (response.statusCode >= 400) {
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
      }

      final dir = await downloadsDirectory();
      final file = await _uniqueFile(dir, fileName);

      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, response.contentLength);
      }
      await sink.flush();
      await sink.close();
      return file;
    } finally {
      client.close();
    }
  }

  /// Returns a non-conflicting file, e.g. `report (1).pdf`.
  Future<File> _uniqueFile(Directory dir, String name) async {
    final safeName = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    var file = File(p.join(dir.path, safeName));
    if (!await file.exists()) return file;

    final base = p.basenameWithoutExtension(safeName);
    final ext = p.extension(safeName);
    var index = 1;
    while (await file.exists()) {
      file = File(p.join(dir.path, '$base ($index)$ext'));
      index++;
    }
    return file;
  }
}
