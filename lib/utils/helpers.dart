/// Small, dependency-free helpers shared across the app.

int _idCounter = 0;

/// Generates a reasonably unique id for models created at runtime.
String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

/// `firstWhereOrNull` without pulling in the `collection` package.
T? firstWhereOrNull<T>(Iterable<T> items, bool Function(T item) test) {
  for (final item in items) {
    if (test(item)) return item;
  }
  return null;
}

/// Derives a file name from a URL, falling back to a timestamped name.
String fileNameFromUrl(String url) {
  try {
    final uri = Uri.parse(url);
    final segments =
        uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (segments.isNotEmpty) {
      final name = segments.last;
      if (name.isNotEmpty) return name;
    }
  } catch (_) {
    // Ignore malformed URLs and use the fallback below.
  }
  return 'download_${DateTime.now().millisecondsSinceEpoch}';
}

/// Pretty-prints a byte count, e.g. `1.4 MB`.
String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var size = bytes.toDouble();
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}

/// Returns a `yyyy-MM-dd` key used to group history entries by day.
String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Human friendly label for a history day group. The localized
/// [today]/[yesterday] strings are supplied by the caller.
String dayLabel(
  DateTime date, {
  required String today,
  required String yesterday,
}) {
  final now = DateTime.now();
  final current = DateTime(now.year, now.month, now.day);
  final that = DateTime(date.year, date.month, date.day);
  final diff = current.difference(that).inDays;
  if (diff == 0) return today;
  if (diff == 1) return yesterday;
  return dayKey(date);
}

/// Short `HH:mm` time label.
String timeLabel(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';
