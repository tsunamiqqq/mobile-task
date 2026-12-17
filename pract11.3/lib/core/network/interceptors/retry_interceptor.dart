import 'package:dio/dio.dart';

class RetryInterceptor extends Interceptor {
  final Dio _dio;
  final int maxRetries;
  final List<Duration> retryDelays;

  RetryInterceptor({
    required this._dio,
    this.maxRetries = 2,
    this.retryDelays = const [
      Duration(milliseconds: 400),
      Duration(milliseconds: 900),
    ],
  });

  bool _shouldRetry(DioException err) {
    final statusCode = err.response?.statusCode;
    if (statusCode != null && statusCode >= 500) {
      return true;
    }
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra['retryAttempt'] as int?) ?? 0;

    if (!_shouldRetry(err) || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    final delay = attempt < retryDelays.length
        ? retryDelays[attempt]
        : retryDelays.last;

    await Future<void>.delayed(delay);

    final nextOptions = err.requestOptions.copyWith(
      extra: {
        ...err.requestOptions.extra,
        'retryAttempt': attempt + 1,
      },
    );

    try {
      final response = await _dio.fetch<dynamic>(nextOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (_) {
      handler.next(err);
    }
  }
}