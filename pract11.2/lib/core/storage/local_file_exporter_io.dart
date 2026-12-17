import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'local_file_exporter.dart';

LocalFileExporter createPlatformFileExporter() => _IoLocalFileExporter();

class _IoLocalFileExporter implements LocalFileExporter {
  final Map<String, String> _tempPaths = {};

  @override
  Future<FileSaveResult> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final safeName = ensureFileNameExtension(fileName, mimeType);
    try {
      final uri = await FilePicker.saveFile(
        fileName: safeName,
        bytes: bytes,
        mimeType: mimeType.isEmpty ? 'application/octet-stream' : mimeType,
      );
      if (uri == null) {
        return const FileSaveResult(saved: false, cancelled: true);
      }

      if (uri.scheme == 'file') {
        final filePath = uri.toFilePath();
        final file = File(filePath);
        if (!file.existsSync() || file.lengthSync() != bytes.length) {
          await file.writeAsBytes(bytes, flush: true);
        }
        return FileSaveResult(saved: true, location: filePath);
      }

      return FileSaveResult(saved: true, location: uri.toString());
    } on MissingPluginException {
      return const FileSaveResult(saved: false);
    } on UnimplementedError {
      return const FileSaveResult(saved: false);
    }
  }

  @override
  Future<String?> createShareableUrl({
    required String fileId,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? savedLocation,
  }) async {
    if (savedLocation != null && savedLocation.isNotEmpty) {
      final savedFile = File(savedLocation);
      if (savedFile.existsSync()) {
        return Uri.file(savedFile.path).toString();
      }
    }

    final safeName = ensureFileNameExtension(fileName, mimeType)
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final previewDir = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}oceandrive_preview',
    );
    if (!previewDir.existsSync()) {
      await previewDir.create(recursive: true);
    }
    final tempFile = File(
      '${previewDir.path}${Platform.pathSeparator}${fileId}_$safeName',
    );
    await tempFile.writeAsBytes(bytes, flush: true);
    _tempPaths[fileId] = tempFile.path;
    return Uri.file(tempFile.path).toString();
  }

  @override
  Future<bool> openUrl(String url) async {
    try {
      var target = url;
      final parsed = Uri.tryParse(url);
      if (parsed != null && parsed.scheme == 'file') {
        target = parsed.toFilePath();
      }
      if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', target]);
        return true;
      }
      if (Platform.isMacOS) {
        await Process.run('open', [target]);
        return true;
      }
      if (Platform.isLinux) {
        await Process.run('xdg-open', [target]);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  void revokeFileUrl(String fileId) {
    final path = _tempPaths.remove(fileId);
    if (path != null) {
      final file = File(path);
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    for (final fileId in _tempPaths.keys.toList()) {
      revokeFileUrl(fileId);
    }
  }
}
