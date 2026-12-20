/// A single visited page.
class HistoryEntry {
  HistoryEntry({
    required this.id,
    required this.title,
    required this.url,
    required this.visitedAt,
  });

  final String id;
  String title;
  final String url;
  DateTime visitedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'visitedAt': visitedAt.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        url: json['url'] as String,
        visitedAt:
            DateTime.tryParse(json['visitedAt'] as String? ?? '') ??
                DateTime.now(),
      );
}
