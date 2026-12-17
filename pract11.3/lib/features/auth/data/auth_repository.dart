import 'package:dio/dio.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/cache_service.dart';
import '../../../core/storage/token_storage.dart';
import 'user_model.dart';

class AuthRepository {
  static const String demoUsername = 'maks';
  static const String demoPassword = 'maximka123';
  static const String _upstreamDemoUsername = 'emilys';
  static const String _upstreamDemoPassword = 'emilyspass';
  static const String _demoAliasKey = 'demo_alias_enabled';

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final CacheService _cacheService;

  AuthRepository({
    required this._dio,
    required this._tokenStorage,
    required this._cacheService,
  });

  UserModel _applyDemoProfile(UserModel upstream) {
    return UserModel(
      id: upstream.id,
      username: demoUsername,
      email: 'maks@gmail.com',
      firstName: 'Максим',
      lastName: 'Кононенко',
      gender: 'male',
      image: '',
    );
  }

  bool _isDemoAliasActive(UserModel upstream) {
    final stored = _cacheService.readJson<Map<String, dynamic>>(_demoAliasKey);
    if (stored != null) {
      return stored['enabled'] == true;
    }
    return upstream.username == _upstreamDemoUsername;
  }

  Future<UserModel> login({
    required String username,
    required String password,
  }) async {
    final online = await _cacheService.hasConnection();
    if (!online) {
      throw const AppException(
        'Для входу потрібне підключення до інтернету.',
        isNetworkError: true,
      );
    }

    final trimmedUsername = username.trim();
    final isCustomDemo =
        trimmedUsername == demoUsername && password == demoPassword;
    final requestUsername =
        isCustomDemo ? _upstreamDemoUsername : trimmedUsername;
    final requestPassword = isCustomDemo ? _upstreamDemoPassword : password;

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: {
          'username': requestUsername,
          'password': requestPassword,
          'expiresInMins': 30,
        },
        options: Options(extra: const {'skipAuth': true}),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException('Порожня відповідь сервера при вході.');
      }

      final accessToken = (data['accessToken'] ?? data['token']) as String?;
      final refreshToken = (data['refreshToken'] as String?) ?? '';

      if (accessToken == null || accessToken.isEmpty) {
        throw const AppException('Сервер не повернув токен авторизації.');
      }

      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      final upstreamUser = UserModel.fromJson(data);
      final user =
          isCustomDemo ? _applyDemoProfile(upstreamUser) : upstreamUser;
      await _cacheService.saveJson(_demoAliasKey, {'enabled': isCustomDemo});
      await _cacheService.saveJson(CacheService.cachedUserKey, user.toJson());
      return user;
    } on DioException catch (error) {
      throw AppException.fromDioException(error);
    }
  }

  Future<bool> hasStoredSession() async {
    final accessToken = await _tokenStorage.getAccessToken();
    final refreshToken = await _tokenStorage.getRefreshToken();
    return (accessToken != null && accessToken.isNotEmpty) ||
        (refreshToken != null && refreshToken.isNotEmpty);
  }

  Future<UserModel> getCurrentUser() async {
    final online = await _cacheService.hasConnection();
    if (!online) {
      final cached = _readCachedUser();
      if (cached != null) {
        return cached;
      }
      throw const AppException(
        'Немає з\'єднання та збережених даних профілю.',
        isNetworkError: true,
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.me);
      final data = response.data;
      if (data == null) {
        throw const AppException('Не вдалося отримати дані профілю.');
      }
      final upstreamUser = UserModel.fromJson(data);
      final user = _isDemoAliasActive(upstreamUser)
          ? _applyDemoProfile(upstreamUser)
          : upstreamUser;
      await _cacheService.saveJson(CacheService.cachedUserKey, user.toJson());
      return user;
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cached = _readCachedUser();
        if (cached != null) {
          return cached;
        }
      }
      throw appError;
    }
  }

  Future<void> refreshSession() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const AppException(
        'Токен оновлення відсутній. Увійдіть повторно.',
        statusCode: 401,
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {
          'refreshToken': refreshToken,
          'expiresInMins': 30,
        },
        options: Options(extra: const {'skipAuth': true}),
      );

      final data = response.data;
      final newAccessToken = (data?['accessToken'] ?? data?['token']) as String?;
      final newRefreshToken = (data?['refreshToken'] as String?) ?? refreshToken;

      if (newAccessToken == null || newAccessToken.isEmpty) {
        throw const AppException('Не вдалося оновити токен доступу.');
      }

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );
    } on DioException catch (error) {
      throw AppException.fromDioException(error);
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearTokens();
    await _cacheService.clearAll();
  }

  UserModel? _readCachedUser() {
    final raw = _cacheService.readJson<Map<String, dynamic>>(
      CacheService.cachedUserKey,
    );
    if (raw == null) {
      return null;
    }
    final cached = UserModel.fromJson(raw);
    return _isDemoAliasActive(cached) ? _applyDemoProfile(cached) : cached;
  }
}