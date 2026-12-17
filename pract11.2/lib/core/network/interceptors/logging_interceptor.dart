import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../../shared/models/network_log_entry.dart';

class NetworkLogStore extends ChangeNotifier {
  final List<NetworkLogEntry> _entries = [];
  int _counter = 0;

  List<NetworkLogEntry> get entries => List.unmodifiable(_entries);

  void add({
    required String method,
    required String path,
    int? statusCode,
    int? durationMs,
    required String tag,
    required String detail,
    bool isError = false,
  }) {
    _counter += 1;
    _entries.insert(
      0,
      NetworkLogEntry(
        id: 'log_$_counter',
        timestamp: DateTime.now(),
        method: method,
        path: path,
        statusCode: statusCode,
        durationMs: durationMs,
        tag: tag,
        detail: detail,
        isError: isError,
      ),
    );
    if (_entries.length > 150) {
      _entries.removeLast();
    }
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }
}

class LoggingInterceptor extends Interceptor {
  static const String _startTimeKey = '_logStartTimeMs';

  final NetworkLogStore logStore;

  LoggingInterceptor({required this.logStore});

  static Interceptor createPrettyLogger() {
    return PrettyDioLogger(
      requestHeader: true,
      requestBody: false,
      responseBody: false,
      responseHeader: false,
      error: true,
      compact: true,
      maxWidth: 90,
      enabled: kDebugMode,
    );
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startTimeKey] = DateTime.now().millisecondsSinceEpoch;
    final hasAuth = options.headers['Authorization'] != null;
    final rangeHeader = options.headers['Range'];
    final parts = <String>[];
    if (hasAuth) parts.add('Bearer JWT');
    if (rangeHeader != null) parts.add('Range: $rangeHeader');
    if (options.headers['X-Image-Compressed'] == 'true') {
      parts.add('Compressed');
    }

    logStore.add(
      method: options.method,
      path: options.path,
      tag: 'REQUEST',
      detail: parts.isEmpty ? 'Відправлено запит' : parts.join(' • '),
    );
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final startMs = response.requestOptions.extra[_startTimeKey] as int?;
    final elapsed = startMs != null
        ? DateTime.now().millisecondsSinceEpoch - startMs
        : null;
    final fromCache = response.extra['fromCache'] == true;

    logStore.add(
      method: response.requestOptions.method,
      path: response.requestOptions.path,
      statusCode: response.statusCode,
      durationMs: elapsed,
      tag: fromCache ? 'CACHE' : 'RESPONSE',
      detail: fromCache
          ? 'Повернуто з кешу'
          : 'Успішна відповідь (${response.statusCode ?? 200})',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final startMs = err.requestOptions.extra[_startTimeKey] as int?;
    final elapsed = startMs != null
        ? DateTime.now().millisecondsSinceEpoch - startMs
        : null;

    logStore.add(
      method: err.requestOptions.method,
      path: err.requestOptions.path,
      statusCode: err.response?.statusCode,
      durationMs: elapsed,
      tag: err.type == DioExceptionType.cancel ? 'CANCEL' : 'ERROR',
      detail: err.message ?? err.type.name,
      isError: err.type != DioExceptionType.cancel,
    );
    handler.next(err);
  }
}