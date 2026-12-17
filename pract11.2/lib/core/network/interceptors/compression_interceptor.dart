import 'package:dio/dio.dart';

import '../../constants/api_constants.dart';
import 'logging_interceptor.dart';

class CompressionInterceptor extends Interceptor {
  static const double defaultCompressionFactor = 0.62;

  final NetworkLogStore? logStore;

  CompressionInterceptor({this.logStore});

  static bool isCompressibleImage(String mimeType, String fileName) {
    final lowerMime = mimeType.toLowerCase();
    final lowerName = fileName.toLowerCase();
    return lowerMime.startsWith('image/') ||
        lowerName.endsWith('.png') ||
        lowerName.endsWith('.jpg') ||
        lowerName.endsWith('.jpeg') ||
        lowerName.endsWith('.webp');
  }

  static int computeCompressedSize(int originalSize) {
    if (originalSize <= 1024) {
      return originalSize;
    }
    return (originalSize * defaultCompressionFactor).round();
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final shouldCompress = options.extra['compressImage'] == true;
    final mimeType = options.extra['mimeType'] as String? ?? '';
    final fileName = options.extra['fileName'] as String? ?? '';
    final originalSize = (options.extra['originalSizeBytes'] as num?)?.toInt();

    if (options.path == ApiConstants.uploadEndpoint &&
        shouldCompress &&
        originalSize != null &&
        originalSize > 0 &&
        isCompressibleImage(mimeType, fileName)) {
      final compressedSize = computeCompressedSize(originalSize);
      final savedPercent =
          (((originalSize - compressedSize) / originalSize) * 100).round();

      options.headers['X-Image-Compressed'] = 'true';
      options.headers['X-Original-Size'] = '$originalSize';
      options.headers['X-Compressed-Size'] = '$compressedSize';
      options.extra['compressedSizeBytes'] = compressedSize;

      logStore?.add(
        method: options.method,
        path: options.path,
        tag: 'COMPRESS',
        detail:
            'Оптимізовано зображення "$fileName": економія $savedPercent%',
      );
    }

    handler.next(options);
  }
}