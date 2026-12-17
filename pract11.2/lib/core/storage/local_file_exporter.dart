import 'dart:typed_data';

import 'local_file_exporter_io.dart'
    if (dart.library.js_interop) 'local_file_exporter_web.dart';

class FileSaveResult {
  final bool saved;
  final bool cancelled;
  final String? location;

  const FileSaveResult({
    required this.saved,
    this.cancelled = false,
    this.location,
  });
}

abstract class LocalFileExporter {
  Future<FileSaveResult> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  });

  Future<String?> createShareableUrl({
    required String fileId,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? savedLocation,
  });

  Future<bool> openUrl(String url);

  void revokeFileUrl(String fileId);

  void dispose();
}

LocalFileExporter createLocalFileExporter() => createPlatformFileExporter();

String ensureFileNameExtension(String fileName, String mimeType) {
  final trimmed = fileName.trim();
  final base = trimmed.isEmpty ? 'file' : trimmed;
  final dotIndex = base.lastIndexOf('.');
  if (dotIndex > 0 && dotIndex < base.length - 1) {
    return base;
  }

  final lowerMime = mimeType.toLowerCase();
  if (lowerMime.contains('png')) return '$base.png';
  if (lowerMime.contains('jpeg') || lowerMime.contains('jpg')) return '$base.jpg';
  if (lowerMime.contains('webp')) return '$base.webp';
  if (lowerMime.contains('pdf')) return '$base.pdf';
  if (lowerMime.contains('zip')) return '$base.zip';
  if (lowerMime.contains('json')) return '$base.json';
  if (lowerMime.contains('text/plain')) return '$base.txt';
  return '$base.bin';
}

String normalizeMimeTypeForView(String mimeType) {
  final trimmed = mimeType.trim();
  if (trimmed.isEmpty) return 'application/octet-stream';
  if (trimmed.toLowerCase() == 'text/plain') {
    return 'text/plain; charset=utf-8';
  }
  return trimmed;
}
