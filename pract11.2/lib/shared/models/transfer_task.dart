import 'dart:typed_data';

import 'file_item.dart';

enum TransferDirection {
  upload,
  download,
}

enum TransferStatus {
  queued,
  inProgress,
  paused,
  completed,
  failed,
  cancelled,
}

class TransferTask {
  final String id;
  final String? fileId;
  final String fileName;
  final String mimeType;
  final TransferDirection direction;
  final int totalBytes;
  final int transferredBytes;
  final TransferStatus status;
  final double speedBytesPerSec;
  final String? errorMessage;
  final bool wasCompressed;
  final int? originalBytes;
  final Uint8List? sourceBytes;
  final bool simulateError;

  const TransferTask({
    required this.id,
    this.fileId,
    required this.fileName,
    required this.mimeType,
    required this.direction,
    required this.totalBytes,
    this.transferredBytes = 0,
    this.status = TransferStatus.queued,
    this.speedBytesPerSec = 0,
    this.errorMessage,
    this.wasCompressed = false,
    this.originalBytes,
    this.sourceBytes,
    this.simulateError = false,
  });

  double get progress {
    if (totalBytes <= 0) return 0;
    final ratio = transferredBytes / totalBytes;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  String get percentLabel => '${(progress * 100).round()}%';

  String get formattedSpeed {
    if (speedBytesPerSec <= 0) {
      return '0 КБ/с';
    }
    if (speedBytesPerSec < 1024 * 1024) {
      return '${(speedBytesPerSec / 1024).toStringAsFixed(0)} КБ/с';
    }
    return '${(speedBytesPerSec / (1024 * 1024)).toStringAsFixed(2)} МБ/с';
  }

  String get formattedProgressBytes =>
      '${FileItem.formatBytes(transferredBytes)} / ${FileItem.formatBytes(totalBytes)}';

  bool get isActive =>
      status == TransferStatus.inProgress || status == TransferStatus.queued;

  bool get isTerminal =>
      status == TransferStatus.completed ||
      status == TransferStatus.failed ||
      status == TransferStatus.cancelled;

  int get compressionSavingsPercent {
    if (!wasCompressed ||
        originalBytes == null ||
        originalBytes! <= totalBytes ||
        originalBytes! <= 0) {
      return 0;
    }
    return (((originalBytes! - totalBytes) / originalBytes!) * 100).round();
  }

  TransferTask copyWith({
    String? id,
    String? fileId,
    String? fileName,
    String? mimeType,
    TransferDirection? direction,
    int? totalBytes,
    int? transferredBytes,
    TransferStatus? status,
    double? speedBytesPerSec,
    String? errorMessage,
    bool clearError = false,
    bool? wasCompressed,
    int? originalBytes,
    Uint8List? sourceBytes,
    bool? simulateError,
  }) {
    return TransferTask(
      id: id ?? this.id,
      fileId: fileId ?? this.fileId,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      direction: direction ?? this.direction,
      totalBytes: totalBytes ?? this.totalBytes,
      transferredBytes: transferredBytes ?? this.transferredBytes,
      status: status ?? this.status,
      speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      wasCompressed: wasCompressed ?? this.wasCompressed,
      originalBytes: originalBytes ?? this.originalBytes,
      sourceBytes: sourceBytes ?? this.sourceBytes,
      simulateError: simulateError ?? this.simulateError,
    );
  }
}