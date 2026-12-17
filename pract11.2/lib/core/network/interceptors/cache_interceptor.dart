import 'package:dio/dio.dart';

import '../../constants/api_constants.dart';
import 'logging_interceptor.dart';

class _CachedResponseEntry {
  final dynamic data;
  final int statusCode;
  final DateTime savedAt;

  const _CachedResponseEntry({
    required this.data,
    required this.statusCode,
    required this.savedAt,
  });
}

class CacheInterceptor extends Interceptor {
  final Duration ttl;
  final NetworkLogStore? logStore;
  final Map<String, _CachedResponseEntry> _cache = {};

  CacheInterceptor({
    this.ttl = const Duration(seconds: 60),
    this.logStore,
  });

  int get cachedEntriesCount => _cache.length;

  void invalidate() {
    if (_cache.isNotEmpty) {
      _cache.clear();
    }
  }

  bool _isCacheableRequest(RequestOptions options) {
    return options.method.toUpperCase() == 'GET' &&
        options.path == ApiConstants.filesEndpoint;
  }

  bool _shouldInvalidate(RequestOptions options) {
    final method = options.method.toUpperCase();
    return method == 'POST' ||
        method == 'PUT' ||
        method == 'PATCH' ||
        method == 'DELETE';
  }

  String _cacheKey(RequestOptions options) =>
      '${options.method.toUpperCase()}:${options.uri}';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isCacheableRequest(options) && options.extra['forceRefresh'] != true) {
      final key = _cacheKey(options);
      final entry = _cache[key];
      if (entry != null &&
          DateTime.now().difference(entry.savedAt) <= ttl) {
        logStore?.add(
          method: options.method,
          path: options.path,
          statusCode: entry.statusCode,
          tag: 'CACHE',
          detail: 'Отримано список файлів із локального кешу',
        );
        handler.resolve(
          Response<dynamic>(
            requestOptions: options,
            data: entry.data,
            statusCode: entry.statusCode,
            extra: const {'fromCache': true},
          ),
          true,
        );
        return;
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    final status = response.statusCode ?? 0;

    if (_isCacheableRequest(options) &&
        status >= 200 &&
        status < 300 &&
        response.extra['fromCache'] != true) {
      _cache[_cacheKey(options)] = _CachedResponseEntry(
        data: response.data,
        statusCode: status,
        savedAt: DateTime.now(),
      );
      logStore?.add(
        method: options.method,
        path: options.path,
        statusCode: status,
        tag: 'CACHE',
        detail: 'Список файлів збережено у кеш',
      );
    } else if (_shouldInvalidate(options) &&
        status >= 200 &&
        status < 300 &&
        (options.path.startsWith(ApiConstants.uploadEndpoint) ||
            options.path.startsWith(ApiConstants.filesEndpoint))) {
      invalidate();
      logStore?.add(
        method: options.method,
        path: options.path,
        tag: 'CACHE',
        detail: 'Кеш інвалідовано після зміни файлів',
      );
    }
    handler.next(response);
  }
}
