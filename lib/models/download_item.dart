/// Lifecycle state of a download.
enum DownloadStatus { running, completed, failed, canceled }

/// A file download and its progress.
class DownloadItem {
  DownloadItem({
    required this.id,
    required this.url,
    required this.fileName,
    this.filePath,
    this.mimeType,
    this.totalBytes = 0,
    this.receivedBytes = 0,
    this.status = DownloadStatus.running,
    required this.createdAt,
    this.error,
  });

  final String id;
  final String url;
  final String fileName;
  String? filePath;
  String? mimeType;
  int totalBytes;
  int receivedBytes;
  DownloadStatus status;
  final DateTime createdAt;
  String? error;

  /// 0.0 - 1.0 when the total size is known, otherwise 0.
  double get progress {
    if (totalBytes <= 0) return 0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  bool get isFinished => status != DownloadStatus.running;

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'fileName': fileName,
        'filePath': filePath,
        'mimeType': mimeType,
        'totalBytes': totalBytes,
        'receivedBytes': receivedBytes,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'error': error,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> json) => DownloadItem(
        id: json['id'] as String,
        url: json['url'] as String,
        fileName: json['fileName'] as String,
        filePath: json['filePath'] as String?,
        mimeType: json['mimeType'] as String?,
        totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
        receivedBytes: (json['receivedBytes'] as num?)?.toInt() ?? 0,
        status: DownloadStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => DownloadStatus.completed,
        ),
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
                DateTime.now(),
        error: json['error'] as String?,
      );
}
