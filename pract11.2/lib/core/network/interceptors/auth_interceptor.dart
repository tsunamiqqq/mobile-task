import 'package:dio/dio.dart';

import '../../../shared/models/auth_tokens.dart';
import '../../constants/api_constants.dart';
import '../../storage/token_storage.dart';
import 'logging_interceptor.dart';

class AuthInterceptor extends QueuedInterceptorsWrapper {
  static const String _retriedKey = '_authRetried';

  final Dio dio;
  final Dio refreshDio;
  final TokenStorage tokenStorage;
  final NetworkLogStore? logStore;
  final void Function(AuthTokens tokens)? onTokensRefreshed;
  final void Function()? onSessionExpired;

  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.tokenStorage,
    this.logStore,
    this.onTokensRefreshed,
    this.onSessionExpired,
  });

  bool _isPublicAuthPath(String path) {
    return path == ApiConstants.loginEndpoint ||
        path == ApiConstants.registerEndpoint ||
        path == ApiConstants.refreshEndpoint;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublicAuthPath(options.path)) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    if (response.statusCode == 401 &&
        !_isPublicAuthPath(response.requestOptions.path) &&
        response.requestOptions.extra[_retriedKey] != true) {
      final retried = await _refreshAndRetry(response.requestOptions);
      if (retried != null) {
        handler.resolve(retried);
        return;
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 &&
        !_isPublicAuthPath(err.requestOptions.path) &&
        err.requestOptions.extra[_retriedKey] != true) {
      final retried = await _refreshAndRetry(err.requestOptions);
      if (retried != null) {
        handler.resolve(retried);
        return;
      }
    }
    handler.next(err);
  }

  Future<Response<dynamic>?> _refreshAndRetry(
    RequestOptions originalOptions,
  ) async {
    final refreshToken = await tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      return null;
    }

    logStore?.add(
      method: originalOptions.method,
      path: originalOptions.path,
      statusCode: 401,
      tag: 'AUTH',
      detail: 'Токен прострочений > запуск оновлення через /auth/refresh',
    );

    try {
      final refreshResponse = await refreshDio.post<Map<String, dynamic>>(
        ApiConstants.refreshEndpoint,
        data: {'refreshToken': refreshToken},
      );

      if (refreshResponse.statusCode != 200 || refreshResponse.data == null) {
        await tokenStorage.clearTokens();
        onSessionExpired?.call();
        return null;
      }

      final newTokens = AuthTokens.fromJson(refreshResponse.data!);
      await tokenStorage.saveTokens(newTokens);
      onTokensRefreshed?.call(newTokens);

      logStore?.add(
        method: 'POST',
        path: ApiConstants.refreshEndpoint,
        statusCode: 200,
        tag: 'REFRESH',
        detail: 'JWT успішно оновлено, повтор запиту ${originalOptions.path}',
      );

      final retryHeaders = Map<String, dynamic>.from(originalOptions.headers);
      retryHeaders['Authorization'] = 'Bearer ${newTokens.accessToken}';

      final retryExtra = Map<String, dynamic>.from(originalOptions.extra);
      retryExtra[_retriedKey] = true;

      final retryData = originalOptions.data is FormData
          ? (originalOptions.data as FormData).clone()
          : originalOptions.data;

      final retryOptions = originalOptions.copyWith(
        data: retryData,
        headers: retryHeaders,
        extra: retryExtra,
      );

      return await refreshDio.fetch<dynamic>(retryOptions);
    } catch (_) {
      logStore?.add(
        method: 'POST',
        path: ApiConstants.refreshEndpoint,
        statusCode: 401,
        tag: 'AUTH',
        detail: 'Не вдалося оновити JWT-токен, сесію завершено',
        isError: true,
      );
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      return null;
    }
  }
}