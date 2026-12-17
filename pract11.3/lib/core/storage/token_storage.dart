import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  Future<String?> getAccessToken();

  Future<String?> getRefreshToken();

  Future<void> clearTokens();
}

class SecureTokenStorage implements TokenStorage {
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memoryFallback = {};

  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _memoryFallback[accessTokenKey] = accessToken;
    _memoryFallback[refreshTokenKey] = refreshToken;
    try {
      await _storage.write(key: accessTokenKey, value: accessToken);
      await _storage.write(key: refreshTokenKey, value: refreshToken);
    } catch (_) {}
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      final value = await _storage.read(key: accessTokenKey);
      if (value != null && value.isNotEmpty) {
        _memoryFallback[accessTokenKey] = value;
        return value;
      }
    } catch (_) {}
    return _memoryFallback[accessTokenKey];
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      final value = await _storage.read(key: refreshTokenKey);
      if (value != null && value.isNotEmpty) {
        _memoryFallback[refreshTokenKey] = value;
        return value;
      }
    } catch (_) {}
    return _memoryFallback[refreshTokenKey];
  }

  @override
  Future<void> clearTokens() async {
    _memoryFallback.clear();
    try {
      await _storage.delete(key: accessTokenKey);
      await _storage.delete(key: refreshTokenKey);
    } catch (_) {}
  }
}