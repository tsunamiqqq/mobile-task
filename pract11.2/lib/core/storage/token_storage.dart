import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../shared/models/auth_tokens.dart';

class TokenStorage {
  static const String _accessTokenKey = 'ftm_access_token';
  static const String _refreshTokenKey = 'ftm_refresh_token';
  static const String _tokenExpiryKey = 'ftm_token_expiry';
  static const String _userEmailKey = 'ftm_user_email';
  static const String _userNameKey = 'ftm_user_name';

  final FlutterSecureStorage? _secureStorage;
  final bool _inMemoryOnly;
  final Map<String, String> _memoryFallback = {};

  TokenStorage({
    FlutterSecureStorage? secureStorage,
    bool inMemoryOnly = false,
  })  : _inMemoryOnly = inMemoryOnly,
        _secureStorage = inMemoryOnly
            ? null
            : (secureStorage ?? const FlutterSecureStorage());

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    if (_inMemoryOnly || _secureStorage == null) {
      return;
    }
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {}
  }

  Future<String?> _read(String key) async {
    if (_memoryFallback.containsKey(key)) {
      return _memoryFallback[key];
    }
    if (_inMemoryOnly || _secureStorage == null) {
      return null;
    }
    try {
      final value = await _secureStorage.read(key: key);
      if (value != null) {
        _memoryFallback[key] = value;
      }
      return value;
    } catch (_) {
      return _memoryFallback[key];
    }
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    if (_inMemoryOnly || _secureStorage == null) {
      return;
    }
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {}
  }

  Future<void> saveTokens(AuthTokens tokens) async {
    await _write(_accessTokenKey, tokens.accessToken);
    await _write(_refreshTokenKey, tokens.refreshToken);
    await _write(_tokenExpiryKey, tokens.expiresAt.toIso8601String());
    await _write(_userEmailKey, tokens.userEmail);
    await _write(_userNameKey, tokens.userName);
  }

  Future<AuthTokens?> readTokens() async {
    final accessToken = await _read(_accessTokenKey);
    final refreshToken = await _read(_refreshTokenKey);
    final expiryRaw = await _read(_tokenExpiryKey);
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return null;
    }
    final expiresAt = expiryRaw != null
        ? (DateTime.tryParse(expiryRaw) ?? DateTime.now())
        : DateTime.now();
    final email = await _read(_userEmailKey) ?? '';
    final name = await _read(_userNameKey) ?? 'Користувач';

    return AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
      userEmail: email,
      userName: name,
    );
  }

  Future<String?> getAccessToken() => _read(_accessTokenKey);

  Future<String?> getRefreshToken() => _read(_refreshTokenKey);

  Future<DateTime?> getTokenExpiry() async {
    final raw = await _read(_tokenExpiryKey);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<bool> hasValidToken() async {
    final tokens = await readTokens();
    if (tokens == null) return false;
    return !tokens.isExpired;
  }

  Future<void> markAccessTokenExpired() async {
    final past = DateTime.now().subtract(const Duration(minutes: 5));
    await _write(_tokenExpiryKey, past.toIso8601String());
  }

  Future<void> clearTokens() async {
    await _delete(_accessTokenKey);
    await _delete(_refreshTokenKey);
    await _delete(_tokenExpiryKey);
    await _delete(_userEmailKey);
    await _delete(_userNameKey);
  }
}