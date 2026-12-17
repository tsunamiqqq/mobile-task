import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/interceptors/compression_interceptor.dart';
import '../../core/network/interceptors/error_interceptor.dart';
import '../../core/network/sample_bytes_generator.dart';
import '../../core/storage/local_file_exporter.dart';
import '../../shared/models/file_item.dart';
import '../../shared/models/transfer_task.dart';

class FileManagerProvider extends ChangeNotifier {
  final DioClient dioClient;
  final LocalFileExporter fileExporter;

  List<FileItem> _files = [];
  int _usedBytes = 0;
  int _quotaBytes = ApiConstants.storageQuotaBytes;
  bool _isLoadingFiles = false;
  bool _hasLoadedOnce = false;
  String? _filesError;
  bool _lastLoadFromCache = false;

  String _searchQuery = '';
  FileCategory? _selectedCategory;

  bool _autoCompressImages = true;
  bool _simulateNextUploadError = false;

  final List<TransferTask> _uploadQueue = [];
  final List<TransferTask> _downloadQueue = [];

  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, List<int>> _partialDownloadBytes = {};
  final Map<String, Uint8List> _downloadedFilesBytes = {};
  final Map<String, String> _savedFileLocations = {};
  final Set<String> _pausingTaskIds = {};

  int _taskCounter = 0;
  int _sampleCounter = 0;

  String? _pendingNotification;
  bool _pendingNotificationIsError = false;

  FileManagerProvider({
    required this.dioClient,
    LocalFileExporter? fileExporter,
  }) : fileExporter = fileExporter ?? createLocalFileExporter();

  List<FileItem> get files => List.unmodifiable(_files);
  int get usedBytes => _usedBytes;
  int get quotaBytes => _quotaBytes;
  int get availableBytes => (_quotaBytes - _usedBytes).clamp(0, _quotaBytes);
  double get storageUsageRatio =>
      _quotaBytes > 0 ? (_usedBytes / _quotaBytes).clamp(0.0, 1.0) : 0.0;

  bool get isLoadingFiles => _isLoadingFiles;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get filesError => _filesError;
  bool get lastLoadFromCache => _lastLoadFromCache;

  String get searchQuery => _searchQuery;
  FileCategory? get selectedCategory => _selectedCategory;
  bool get autoCompressImages => _autoCompressImages;
  bool get simulateNextUploadError => _simulateNextUploadError;

  List<TransferTask> get uploadQueue => List.unmodifiable(_uploadQueue);
  List<TransferTask> get downloadQueue => List.unmodifiable(_downloadQueue);

  int get activeUploadsCount =>
      _uploadQueue.where((t) => t.isActive).length;
  int get activeDownloadsCount =>
      _downloadQueue.where((t) => t.isActive || t.status == TransferStatus.paused).length;
  int get downloadedFilesCount =>
      _files.where((f) => f.isDownloaded).length;

  String? get pendingNotification => _pendingNotification;
  bool get pendingNotificationIsError => _pendingNotificationIsError;

  List<FileItem> get filteredFiles {
    final query = _searchQuery.trim().toLowerCase();
    return _files.where((file) {
      final matchesCategory =
          _selectedCategory == null || file.category == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          file.name.toLowerCase().contains(query) ||
          file.categoryLabel.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _emitNotification(String message, {bool isError = false}) {
    _pendingNotification = message;
    _pendingNotificationIsError = isError;
    notifyListeners();
  }

  void clearNotification() {
    _pendingNotification = null;
    _pendingNotificationIsError = false;
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(FileCategory? category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setAutoCompressImages(bool value) {
    if (_autoCompressImages == value) return;
    _autoCompressImages = value;
    notifyListeners();
  }

  void setSimulateNextUploadError(bool value) {
    if (_simulateNextUploadError == value) return;
    _simulateNextUploadError = value;
    notifyListeners();
  }

  Uint8List? getPreviewBytes(FileItem file) {
    return _downloadedFilesBytes[file.id] ??
        file.bytes ??
        dioClient.getPreviewBytes(file.id);
  }

  Future<String> resolveShareLink(FileItem file) async {
    final bytes = getPreviewBytes(file);
    if (bytes != null && bytes.isNotEmpty) {
      final url = await fileExporter.createShareableUrl(
        fileId: file.id,
        fileName: file.name,
        bytes: bytes,
        mimeType: file.mimeType,
        savedLocation: _savedFileLocations[file.id],
      );
      if (url != null && url.isNotEmpty) {
        return url;
      }
    }
    return file.downloadUrl.isNotEmpty
        ? file.downloadUrl
        : '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/${file.id}';
  }

  Future<bool> openShareLink(String url) {
    return fileExporter.openUrl(url);
  }

  Future<void> loadFiles({bool forceRefresh = false}) async {
    _isLoadingFiles = true;
    _filesError = null;
    notifyListeners();

    try {
      final response = await dioClient.fetchFiles(forceRefresh: forceRefresh);
      _files = response.files.map((item) {
        final localBytes = _downloadedFilesBytes[item.id];
        return item.copyWith(
          isDownloaded: localBytes != null || item.isDownloaded,
          bytes: localBytes,
        );
      }).toList();
      _usedBytes = response.usedBytes;
      _quotaBytes = response.quotaBytes;
      _lastLoadFromCache = response.fromCache;
      _hasLoadedOnce = true;
    } catch (error) {
      _filesError = ErrorInterceptor.extractMessage(error);
    } finally {
      _isLoadingFiles = false;
      notifyListeners();
    }
  }

  Future<void> pickAndEnqueueFiles() async {
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Оберіть файли для завантаження',
        type: FileType.any,
      );
      if (picked.isEmpty) {
        return;
      }
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        final mimeType = FileItem.mimeTypeFromFileName(file.name);
        await enqueueUpload(
          fileName: file.name,
          bytes: bytes,
          mimeType: mimeType,
        );
      }
    } catch (error) {
      _emitNotification(
        'Не вдалося відкрити вибір файлів: $error',
        isError: true,
      );
    }
  }

  Future<void> enqueueSampleImage() async {
    _sampleCounter += 1;
    final bytes = SampleBytesGenerator.generateTealPng(
      width: 180,
      height: 110,
      variant: _sampleCounter,
      targetMinBytes: 420 * 1024,
    );
    await enqueueUpload(
      fileName: 'ocean_photo_$_sampleCounter.png',
      bytes: bytes,
      mimeType: 'image/png',
    );
  }

  Future<void> enqueueSamplePdf() async {
    _sampleCounter += 1;
    final bytes = SampleBytesGenerator.generateSamplePdfBytes(
      title: 'Аналітичний звіт #$_sampleCounter',
      body: 'Згенерований PDF-файл для перевірки черги завантаження Dio.',
      targetBytes: 510 * 1024,
    );
    await enqueueUpload(
      fileName: 'cloud_report_$_sampleCounter.pdf',
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  Future<void> enqueueSampleText() async {
    _sampleCounter += 1;
    final bytes = SampleBytesGenerator.generateSampleTextBytes(
      content:
          'Нотатка #$_sampleCounter\nСтворено: ${DateTime.now().toIso8601String()}\nСтатус: готово до завантаження через DioClient.',
      targetBytes: 240 * 1024,
    );
    await enqueueUpload(
      fileName: 'study_note_$_sampleCounter.txt',
      bytes: bytes,
      mimeType: 'text/plain',
    );
  }

  Future<void> enqueueUpload({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    bool? simulateErrorOverride,
  }) async {
    _taskCounter += 1;
    final taskId = 'up_$_taskCounter';
    final willCompress = _autoCompressImages &&
        CompressionInterceptor.isCompressibleImage(mimeType, fileName);
    final compressedSize = willCompress
        ? CompressionInterceptor.computeCompressedSize(bytes.length)
        : bytes.length;
    final shouldSimulateError =
        simulateErrorOverride ?? _simulateNextUploadError;

    final task = TransferTask(
      id: taskId,
      fileName: fileName,
      mimeType: mimeType,
      direction: TransferDirection.upload,
      totalBytes: willCompress ? compressedSize : bytes.length,
      transferredBytes: 0,
      status: TransferStatus.queued,
      wasCompressed: willCompress,
      originalBytes: willCompress ? bytes.length : null,
      sourceBytes: bytes,
      simulateError: shouldSimulateError,
    );

    _uploadQueue.insert(0, task);
    notifyListeners();

    unawaited(_executeUpload(taskId));
  }

  Future<void> _executeUpload(String taskId) async {
    final index = _uploadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = _uploadQueue[index];
    final sourceBytes = task.sourceBytes;
    if (sourceBytes == null) return;

    final cancelToken = CancelToken();
    _cancelTokens[taskId] = cancelToken;

    _updateUploadTask(
      taskId,
      (current) => current.copyWith(
        status: TransferStatus.inProgress,
        transferredBytes: 0,
        speedBytesPerSec: 0,
        clearError: true,
      ),
    );

    final stopwatch = Stopwatch()..start();

    try {
      final uploadedFile = await dioClient.uploadFile(
        fileName: task.fileName,
        bytes: sourceBytes,
        mimeType: task.mimeType,
        cancelToken: cancelToken,
        compressImage: task.wasCompressed,
        simulateError: task.simulateError,
        onSendProgress: (sent, total) {
          final elapsedSeconds = stopwatch.elapsedMilliseconds / 1000.0;
          final speed = elapsedSeconds > 0.05 ? sent / elapsedSeconds : 0.0;
          final displayTotal = task.totalBytes;
          final ratio = total > 0 ? (sent / total).clamp(0.0, 1.0) : 0.0;
          final scaledSent = (displayTotal * ratio).round();
          _updateUploadTask(
            taskId,
            (current) => current.copyWith(
              transferredBytes: scaledSent,
              speedBytesPerSec: speed,
            ),
          );
        },
      );

      stopwatch.stop();
      _cancelTokens.remove(taskId);

      _updateUploadTask(
        taskId,
        (current) => current.copyWith(
          fileId: uploadedFile.id,
          totalBytes: uploadedFile.sizeBytes,
          transferredBytes: uploadedFile.sizeBytes,
          status: TransferStatus.completed,
          speedBytesPerSec: 0,
          simulateError: false,
        ),
      );

      _emitNotification('Файл "${uploadedFile.name}" завантажено у хмару');
      await loadFiles(forceRefresh: true);
    } on DioException catch (error) {
      stopwatch.stop();
      _cancelTokens.remove(taskId);

      if (error.type == DioExceptionType.cancel) {
        _updateUploadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.cancelled,
            speedBytesPerSec: 0,
            errorMessage: 'Завантаження скасовано',
          ),
        );
      } else {
        final msg = ErrorInterceptor.extractMessage(error);
        _updateUploadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.failed,
            speedBytesPerSec: 0,
            errorMessage: msg,
          ),
        );
        _emitNotification('Помилка завантаження: $msg', isError: true);
      }
    } catch (error) {
      stopwatch.stop();
      _cancelTokens.remove(taskId);
      _updateUploadTask(
        taskId,
        (current) => current.copyWith(
          status: TransferStatus.failed,
          speedBytesPerSec: 0,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  void cancelUpload(String taskId) {
    final token = _cancelTokens.remove(taskId);
    if (token != null && !token.isCancelled) {
      token.cancel('Скасовано користувачем');
    }
    _updateUploadTask(
      taskId,
      (current) => current.copyWith(
        status: TransferStatus.cancelled,
        speedBytesPerSec: 0,
        errorMessage: 'Завантаження скасовано користувачем',
      ),
    );
  }

  Future<void> retryUpload(String taskId) async {
    final index = _uploadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    _updateUploadTask(
      taskId,
      (current) => current.copyWith(
        simulateError: false,
        status: TransferStatus.queued,
        transferredBytes: 0,
        clearError: true,
      ),
    );
    unawaited(_executeUpload(taskId));
  }

  void removeUploadTask(String taskId) {
    cancelUpload(taskId);
    _uploadQueue.removeWhere((t) => t.id == taskId);
    notifyListeners();
  }

  void clearFinishedUploads() {
    _uploadQueue.removeWhere((t) => t.isTerminal);
    notifyListeners();
  }

  Future<void> startDownload(FileItem file) async {
    final existingIndex = _downloadQueue.indexWhere(
      (t) =>
          t.fileId == file.id &&
          (t.status == TransferStatus.inProgress ||
              t.status == TransferStatus.queued),
    );
    if (existingIndex != -1) {
      return;
    }

    final pausedIndex = _downloadQueue.indexWhere(
      (t) => t.fileId == file.id && t.status == TransferStatus.paused,
    );
    if (pausedIndex != -1) {
      await resumeDownload(_downloadQueue[pausedIndex].id);
      return;
    }

    _taskCounter += 1;
    final taskId = 'dl_$_taskCounter';
    final task = TransferTask(
      id: taskId,
      fileId: file.id,
      fileName: file.name,
      mimeType: file.mimeType,
      direction: TransferDirection.download,
      totalBytes: file.sizeBytes,
      transferredBytes: 0,
      status: TransferStatus.queued,
    );

    _partialDownloadBytes[taskId] = <int>[];
    _downloadQueue.insert(0, task);
    notifyListeners();

    unawaited(_executeDownload(taskId));
  }

  Future<void> _executeDownload(String taskId) async {
    final index = _downloadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = _downloadQueue[index];
    final fileId = task.fileId;
    if (fileId == null) return;

    final buffer = _partialDownloadBytes.putIfAbsent(taskId, () => <int>[]);
    final startByte = buffer.length;

    final cancelToken = CancelToken();
    _cancelTokens[taskId] = cancelToken;
    _pausingTaskIds.remove(taskId);

    _updateDownloadTask(
      taskId,
      (current) => current.copyWith(
        status: TransferStatus.inProgress,
        transferredBytes: startByte,
        clearError: true,
      ),
    );

    final stopwatch = Stopwatch()..start();
    var sessionBytesReceived = 0;

    try {
      final response = await dioClient.downloadFileStream(
        fileId: fileId,
        startByte: startByte,
        cancelToken: cancelToken,
      );

      final body = response.data;
      if (body == null) {
        throw DioException(
          requestOptions: response.requestOptions,
          message: 'Порожня відповідь сервера при скачуванні файлу',
        );
      }

      final contentLength =
          int.tryParse(response.headers.value(Headers.contentLengthHeader) ?? '');
      final computedTotal =
          contentLength != null ? startByte + contentLength : task.totalBytes;

      if (computedTotal > 0 && computedTotal != task.totalBytes) {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(totalBytes: computedTotal),
        );
      }

      await for (final chunk in body.stream) {
        if (cancelToken.isCancelled) {
          break;
        }
        buffer.addAll(chunk);
        sessionBytesReceived += chunk.length;
        final elapsedSec = stopwatch.elapsedMilliseconds / 1000.0;
        final speed =
            elapsedSec > 0.04 ? sessionBytesReceived / elapsedSec : 0.0;

        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            transferredBytes: buffer.length,
            speedBytesPerSec: speed,
          ),
        );
      }

      stopwatch.stop();
      _cancelTokens.remove(taskId);

      if (_pausingTaskIds.remove(taskId)) {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.paused,
            speedBytesPerSec: 0,
            transferredBytes: buffer.length,
          ),
        );
        return;
      }

      if (cancelToken.isCancelled) {
        _partialDownloadBytes.remove(taskId);
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.cancelled,
            speedBytesPerSec: 0,
            errorMessage: 'Встановлення скасовано',
          ),
        );
        return;
      }

      final completedBytes = Uint8List.fromList(buffer);
      _partialDownloadBytes.remove(taskId);

      final targetFile = _files.where((item) => item.id == fileId).firstOrNull;
      final mimeType = targetFile?.mimeType ??
          FileItem.mimeTypeFromFileName(task.fileName);

      final saveResult = await fileExporter.saveFile(
        fileName: task.fileName,
        bytes: completedBytes,
        mimeType: mimeType,
      );

      if (saveResult.cancelled) {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.cancelled,
            speedBytesPerSec: 0,
            errorMessage: 'Встановлення скасовано',
          ),
        );
        return;
      }

      if (saveResult.location != null && saveResult.location!.isNotEmpty) {
        _savedFileLocations[fileId] = saveResult.location!;
      }

      _downloadedFilesBytes[fileId] = completedBytes;

      _files = _files.map((item) {
        if (item.id == fileId) {
          return item.copyWith(isDownloaded: true, bytes: completedBytes);
        }
        return item;
      }).toList();

      _updateDownloadTask(
        taskId,
        (current) => current.copyWith(
          totalBytes: completedBytes.length,
          transferredBytes: completedBytes.length,
          status: TransferStatus.completed,
          speedBytesPerSec: 0,
        ),
      );

      _emitNotification('Файл "${task.fileName}" успішно скачано');
    } on DioException catch (error) {
      stopwatch.stop();
      _cancelTokens.remove(taskId);

      if (_pausingTaskIds.remove(taskId)) {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.paused,
            speedBytesPerSec: 0,
            transferredBytes: buffer.length,
          ),
        );
      } else if (error.type == DioExceptionType.cancel) {
        _partialDownloadBytes.remove(taskId);
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.cancelled,
            speedBytesPerSec: 0,
            errorMessage: 'Встановлення скасовано користувачем',
          ),
        );
      } else {
        final msg = ErrorInterceptor.extractMessage(error);
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.failed,
            speedBytesPerSec: 0,
            errorMessage: msg,
          ),
        );
        _emitNotification('Помилка встановлення: $msg', isError: true);
      }
    } catch (error) {
      stopwatch.stop();
      _cancelTokens.remove(taskId);
      if (_pausingTaskIds.remove(taskId)) {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.paused,
            speedBytesPerSec: 0,
            transferredBytes: buffer.length,
          ),
        );
      } else {
        _updateDownloadTask(
          taskId,
          (current) => current.copyWith(
            status: TransferStatus.failed,
            speedBytesPerSec: 0,
            errorMessage: error.toString(),
          ),
        );
      }
    }
  }

  void pauseDownload(String taskId) {
    final index = _downloadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    if (_downloadQueue[index].status != TransferStatus.inProgress) return;

    _pausingTaskIds.add(taskId);
    final token = _cancelTokens.remove(taskId);
    if (token != null && !token.isCancelled) {
      token.cancel('Призупинено користувачем');
    }
    _updateDownloadTask(
      taskId,
      (current) => current.copyWith(
        status: TransferStatus.paused,
        speedBytesPerSec: 0,
      ),
    );
  }

  Future<void> resumeDownload(String taskId) async {
    final index = _downloadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    final status = _downloadQueue[index].status;
    if (status != TransferStatus.paused && status != TransferStatus.failed) {
      return;
    }
    unawaited(_executeDownload(taskId));
  }

  void cancelDownload(String taskId) {
    _pausingTaskIds.remove(taskId);
    final token = _cancelTokens.remove(taskId);
    if (token != null && !token.isCancelled) {
      token.cancel('Скасовано користувачем');
    }
    _partialDownloadBytes.remove(taskId);
    _updateDownloadTask(
      taskId,
      (current) => current.copyWith(
        status: TransferStatus.cancelled,
        speedBytesPerSec: 0,
        errorMessage: 'Встановлення скасовано',
      ),
    );
  }

  void removeDownloadTask(String taskId) {
    cancelDownload(taskId);
    _downloadQueue.removeWhere((t) => t.id == taskId);
    notifyListeners();
  }

  void clearFinishedDownloads() {
    _downloadQueue.removeWhere((t) => t.isTerminal);
    notifyListeners();
  }

  Future<void> downloadAllPending() async {
    final candidates = _files.where((f) => !f.isDownloaded).toList();
    if (candidates.isEmpty) {
      _emitNotification('Усі файли вже скачано локально');
      return;
    }
    for (final file in candidates) {
      await startDownload(file);
    }
  }

  Future<bool> renameFile(String fileId, String newName) async {
    try {
      final updated = await dioClient.renameFile(
        fileId: fileId,
        newName: newName,
      );
      _files = _files.map((item) {
        if (item.id == fileId) {
          return updated.copyWith(
            isDownloaded: item.isDownloaded,
            bytes: _downloadedFilesBytes[fileId] ?? item.bytes,
          );
        }
        return item;
      }).toList();
      _emitNotification('Файл перейменовано на "${updated.name}"');
      return true;
    } catch (error) {
      _emitNotification(ErrorInterceptor.extractMessage(error), isError: true);
      return false;
    }
  }

  Future<bool> deleteFile(String fileId) async {
    try {
      final targetName = _files
          .where((f) => f.id == fileId)
          .map((f) => f.name)
          .firstOrNull;
      await dioClient.deleteFile(fileId);
      _downloadedFilesBytes.remove(fileId);
      _savedFileLocations.remove(fileId);
      fileExporter.revokeFileUrl(fileId);
      _files = _files.where((f) => f.id != fileId).toList();
      _usedBytes = _files.fold<int>(0, (sum, f) => sum + f.sizeBytes);
      _emitNotification(
        targetName != null
            ? 'Файл "$targetName" видалено зі сховища'
            : 'Файл видалено',
      );
      return true;
    } catch (error) {
      _emitNotification(ErrorInterceptor.extractMessage(error), isError: true);
      return false;
    }
  }

  Future<bool> testJwtRefreshFlow() async {
    try {
      await dioClient.simulateTokenExpiry();
      await loadFiles(forceRefresh: true);
      if (_filesError == null) {
        _emitNotification(
          '401 перехоплено > JWT оновлено > GET /files виконано успішно',
        );
        return true;
      }
      _emitNotification(_filesError!, isError: true);
      return false;
    } catch (error) {
      _emitNotification(ErrorInterceptor.extractMessage(error), isError: true);
      return false;
    }
  }

  void resetForLogout() {
    for (final token in _cancelTokens.values) {
      if (!token.isCancelled) {
        token.cancel('Вихід із системи');
      }
    }
    _cancelTokens.clear();
    _partialDownloadBytes.clear();
    _downloadedFilesBytes.clear();
    _savedFileLocations.clear();
    fileExporter.dispose();
    _pausingTaskIds.clear();
    _uploadQueue.clear();
    _downloadQueue.clear();
    _files = [];
    _usedBytes = 0;
    _hasLoadedOnce = false;
    _filesError = null;
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
  }

  void _updateUploadTask(
    String taskId,
    TransferTask Function(TransferTask current) updater,
  ) {
    final index = _uploadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    _uploadQueue[index] = updater(_uploadQueue[index]);
    notifyListeners();
  }

  void _updateDownloadTask(
    String taskId,
    TransferTask Function(TransferTask current) updater,
  ) {
    final index = _downloadQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    _downloadQueue[index] = updater(_downloadQueue[index]);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final token in _cancelTokens.values) {
      if (!token.isCancelled) {
        token.cancel('Dispose');
      }
    }
    fileExporter.dispose();
    super.dispose();
  }
}