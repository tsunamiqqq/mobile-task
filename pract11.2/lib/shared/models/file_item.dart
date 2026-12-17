import 'dart:typed_data';

enum FileCategory {
  image,
  pdf,
  document,
  archive,
  other,
}

class FileItem {
  final String id;
  final String name;
  final int sizeBytes;
  final String mimeType;
  final FileCategory category;
  final DateTime uploadedAt;
  final String downloadUrl;
  final bool isCompressed;
  final int? originalSizeBytes;
  final bool isDownloaded;
  final String? contentPreview;
  final Uint8List? bytes;

  const FileItem({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.mimeType,
    required this.category,
    required this.uploadedAt,
    required this.downloadUrl,
    this.isCompressed = false,
    this.originalSizeBytes,
    this.isDownloaded = false,
    this.contentPreview,
    this.bytes,
  });

  int get compressionSavingsPercent {
    if (!isCompressed ||
        originalSizeBytes == null ||
        originalSizeBytes! <= sizeBytes ||
        originalSizeBytes! <= 0) {
      return 0;
    }
    return (((originalSizeBytes! - sizeBytes) / originalSizeBytes!) * 100)
        .round();
  }

  String get formattedSize => formatBytes(sizeBytes);

  String get categoryLabel {
    switch (category) {
      case FileCategory.image:
        return 'Зображення';
      case FileCategory.pdf:
        return 'PDF';
      case FileCategory.document:
        return 'Документ';
      case FileCategory.archive:
        return 'Архів';
      case FileCategory.other:
        return 'Файл';
    }
  }

  static FileCategory categoryFromNameAndMime(String name, String mimeType) {
    final lowerName = name.toLowerCase();
    final lowerMime = mimeType.toLowerCase();
    if (lowerMime.startsWith('image/') ||
        lowerName.endsWith('.png') ||
        lowerName.endsWith('.jpg') ||
        lowerName.endsWith('.jpeg') ||
        lowerName.endsWith('.webp') ||
        lowerName.endsWith('.gif')) {
      return FileCategory.image;
    }
    if (lowerMime == 'application/pdf' || lowerName.endsWith('.pdf')) {
      return FileCategory.pdf;
    }
    if (lowerMime.startsWith('text/') ||
        lowerMime.contains('json') ||
        lowerName.endsWith('.txt') ||
        lowerName.endsWith('.md') ||
        lowerName.endsWith('.json') ||
        lowerName.endsWith('.docx') ||
        lowerName.endsWith('.csv')) {
      return FileCategory.document;
    }
    if (lowerMime.contains('zip') ||
        lowerName.endsWith('.zip') ||
        lowerName.endsWith('.rar') ||
        lowerName.endsWith('.tar') ||
        lowerName.endsWith('.gz')) {
      return FileCategory.archive;
    }
    return FileCategory.other;
  }

  static String mimeTypeFromFileName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.txt') || lower.endsWith('.md')) return 'text/plain';
    if (lower.endsWith('.json')) return 'application/json';
    if (lower.endsWith('.zip')) return 'application/zip';
    return 'application/octet-stream';
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes Б';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} КБ';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} МБ';
  }

  factory FileItem.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? 'untitled';
    final mimeType =
        json['mimeType'] as String? ?? mimeTypeFromFileName(name);
    final uploadedAtRaw = json['uploadedAt'] as String?;

    return FileItem(
      id: json['id'] as String? ?? '',
      name: name,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      mimeType: mimeType,
      category: categoryFromNameAndMime(name, mimeType),
      uploadedAt: uploadedAtRaw != null
          ? DateTime.tryParse(uploadedAtRaw) ?? DateTime.now()
          : DateTime.now(),
      downloadUrl: json['downloadUrl'] as String? ?? '',
      isCompressed: json['isCompressed'] as bool? ?? false,
      originalSizeBytes: (json['originalSizeBytes'] as num?)?.toInt(),
      isDownloaded: json['isDownloaded'] as bool? ?? false,
      contentPreview: json['contentPreview'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'sizeBytes': sizeBytes,
      'mimeType': mimeType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'downloadUrl': downloadUrl,
      'isCompressed': isCompressed,
      'originalSizeBytes': originalSizeBytes,
      'isDownloaded': isDownloaded,
      'contentPreview': contentPreview,
    };
  }

  FileItem copyWith({
    String? id,
    String? name,
    int? sizeBytes,
    String? mimeType,
    FileCategory? category,
    DateTime? uploadedAt,
    String? downloadUrl,
    bool? isCompressed,
    int? originalSizeBytes,
    bool? isDownloaded,
    String? contentPreview,
    Uint8List? bytes,
  }) {
    final nextName = name ?? this.name;
    final nextMime = mimeType ?? this.mimeType;
    return FileItem(
      id: id ?? this.id,
      name: nextName,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mimeType: nextMime,
      category: category ?? categoryFromNameAndMime(nextName, nextMime),
      uploadedAt: uploadedAt ?? this.uploadedAt,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      isCompressed: isCompressed ?? this.isCompressed,
      originalSizeBytes: originalSizeBytes ?? this.originalSizeBytes,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      contentPreview: contentPreview ?? this.contentPreview,
      bytes: bytes ?? this.bytes,
    );
  }
}