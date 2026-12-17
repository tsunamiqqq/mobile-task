import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'local_file_exporter.dart';

@JS('showSaveFilePicker')
external JSFunction? get _showSaveFilePickerFn;

@JS('showSaveFilePicker')
external JSPromise<web.FileSystemFileHandle> _showSaveFilePicker(
  _SaveFilePickerOptions options,
);

extension type _SaveFilePickerOptions._(JSObject _) implements JSObject {
  external factory _SaveFilePickerOptions({
    String suggestedName,
    JSArray<_FilePickerAcceptType> types,
  });
}

extension type _FilePickerAcceptType._(JSObject _) implements JSObject {
  external factory _FilePickerAcceptType({JSAny accept});
}

class _CachedBlobUrl {
  final String url;
  final int byteLength;
  final String fileName;

  const _CachedBlobUrl({
    required this.url,
    required this.byteLength,
    required this.fileName,
  });
}

LocalFileExporter createPlatformFileExporter() => _WebLocalFileExporter();

class _WebLocalFileExporter implements LocalFileExporter {
  final Map<String, _CachedBlobUrl> _blobUrls = {};

  String _extensionOf(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      return fileName.substring(dotIndex).toLowerCase();
    }
    return '.bin';
  }

  String _baseMimeType(String mimeType) {
    final clean = mimeType.split(';').first.trim();
    return clean.isEmpty ? 'application/octet-stream' : clean;
  }

  @override
  Future<FileSaveResult> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final safeName = ensureFileNameExtension(fileName, mimeType);
    final baseMime = _baseMimeType(mimeType);
    final extension = _extensionOf(safeName);

    if (_showSaveFilePickerFn != null) {
      try {
        final handle = await _showSaveFilePicker(
          _SaveFilePickerOptions(
            suggestedName: safeName,
            types: [
              _FilePickerAcceptType(
                accept: {
                  baseMime: [extension],
                }.jsify()!,
              ),
            ].toJS,
          ),
        ).toDart;

        final writable = await handle.createWritable().toDart;
        await writable.write(bytes.toJS).toDart;
        await writable.close().toDart;
        return FileSaveResult(saved: true, location: handle.name);
      } catch (error) {
        if (error case web.DOMException(name: 'AbortError')) {
          return const FileSaveResult(saved: false, cancelled: true);
        }
      }
    }

    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: normalizeMimeTypeForView(mimeType)),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = safeName
      ..style.display = 'none';

    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();

    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 5),
        () => web.URL.revokeObjectURL(url),
      ),
    );

    return FileSaveResult(saved: true, location: safeName);
  }

  @override
  Future<String?> createShareableUrl({
    required String fileId,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? savedLocation,
  }) async {
    final existing = _blobUrls[fileId];
    if (existing != null &&
        existing.byteLength == bytes.length &&
        existing.fileName == fileName) {
      return existing.url;
    }

    if (existing != null) {
      web.URL.revokeObjectURL(existing.url);
    }

    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: normalizeMimeTypeForView(mimeType)),
    );
    final url = web.URL.createObjectURL(blob);
    _blobUrls[fileId] = _CachedBlobUrl(
      url: url,
      byteLength: bytes.length,
      fileName: fileName,
    );
    return url;
  }

  @override
  Future<bool> openUrl(String url) async {
    web.window.open(url, '_blank');
    return true;
  }

  @override
  void revokeFileUrl(String fileId) {
    final existing = _blobUrls.remove(fileId);
    if (existing != null) {
      web.URL.revokeObjectURL(existing.url);
    }
  }

  @override
  void dispose() {
    for (final entry in _blobUrls.values) {
      web.URL.revokeObjectURL(entry.url);
    }
    _blobUrls.clear();
  }
}
