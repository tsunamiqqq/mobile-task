class NetworkLogEntry {
  final String id;
  final DateTime timestamp;
  final String method;
  final String path;
  final int? statusCode;
  final int? durationMs;
  final String tag;
  final String detail;
  final bool isError;

  const NetworkLogEntry({
    required this.id,
    required this.timestamp,
    required this.method,
    required this.path,
    this.statusCode,
    this.durationMs,
    required this.tag,
    required this.detail,
    this.isError = false,
  });

  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
