enum DownloadStatus { queued, downloading, done, failed }

/// One video saved for offline watching. Only file names are stored because
/// the app folder path changes between installs on iOS.
class DownloadItem {
  const DownloadItem({
    required this.youtubeId,
    required this.title,
    required this.isShort,
    this.status = DownloadStatus.queued,
    this.received = 0,
    this.total = 0,
    this.quality = '',
    this.error,
    required this.addedAt,
  });

  final String youtubeId;
  final String title;
  final bool isShort;
  final DownloadStatus status;
  final int received;
  final int total;
  final String quality;
  final String? error;
  final DateTime addedAt;

  String get videoFile => '$youtubeId.mp4';
  String get partFile => '$youtubeId.part';
  String get thumbFile => '$youtubeId.jpg';

  double get progress => total == 0 ? 0 : (received / total).clamp(0, 1).toDouble();
  bool get isDone => status == DownloadStatus.done;
  bool get isActive => status == DownloadStatus.queued || status == DownloadStatus.downloading;

  DownloadItem copyWith({
    DownloadStatus? status,
    int? received,
    int? total,
    String? quality,
    String? error,
    bool clearError = false,
  }) => DownloadItem(
    youtubeId: youtubeId,
    title: title,
    isShort: isShort,
    status: status ?? this.status,
    received: received ?? this.received,
    total: total ?? this.total,
    quality: quality ?? this.quality,
    error: clearError ? null : error ?? this.error,
    addedAt: addedAt,
  );

  Map<String, dynamic> toJson() => {
    'youtubeId': youtubeId,
    'title': title,
    'isShort': isShort,
    'status': status.name,
    'received': received,
    'total': total,
    'quality': quality,
    'error': error,
    'addedAt': addedAt.toIso8601String(),
  };

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
    youtubeId: j['youtubeId'] as String,
    title: j['title'] as String? ?? '',
    isShort: j['isShort'] as bool? ?? false,
    status: DownloadStatus.values.asNameMap()[j['status']] ?? DownloadStatus.failed,
    received: j['received'] as int? ?? 0,
    total: j['total'] as int? ?? 0,
    quality: j['quality'] as String? ?? '',
    error: j['error'] as String?,
    addedAt: DateTime.tryParse(j['addedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

String formatBytes(int bytes) {
  if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
  final mb = bytes / (1024 * 1024);
  if (mb < 1024) return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
  return '${(mb / 1024).toStringAsFixed(1)} GB';
}
