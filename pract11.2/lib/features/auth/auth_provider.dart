import 'package:flutter/foundation.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/interceptors/error_interceptor.dart';
import '../../core/storage/token_storage.dart';
import '../../shared/models/auth_tokens.dart';

enum AuthStatus {
  initializing,
  authenticated,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  final DioClient dioClient;
  final TokenStorage tokenStorage;

  AuthStatus _status = AuthStatus.initializing;
  AuthTokens? _tokens;
  bool _isBusy = false;
  String? _errorMessage;

  AuthProvider({
    required this.dioClient,
    required this.tokenStorage,
  });

  AuthStatus get status => _status;
  AuthTokens? get tokens => _tokens;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> checkInitialSession() async {
    _status = AuthStatus.initializing;
    notifyListeners();

    final saved = await tokenStorage.readTokens();
    if (saved == null) {
      _tokens = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    if (!saved.isExpired) {
      _tokens = saved;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return;
    }

    try {
      await dioClient.fetchFiles(forceRefresh: true);
      final refreshed = await tokenStorage.readTokens();
      if (refreshed != null && !refreshed.isExpired) {
        _tokens = refreshed;
        _status = AuthStatus.authenticated;
      } else {
        await tokenStorage.clearTokens();
        _tokens = null;
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      await tokenStorage.clearTokens();
      _tokens = null;
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await dioClient.login(
        email: email,
        password: password,
      );
      _tokens = result;
      _status = AuthStatus.authenticated;
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = ErrorInterceptor.extractMessage(error);
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await dioClient.register(
        name: name,
        email: email,
        password: password,
      );
      _tokens = result;
      _status = AuthStatus.authenticated;
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = ErrorInterceptor.extractMessage(error);
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  void handleTokensRefreshed(AuthTokens updatedTokens) {
    _tokens = updatedTokens;
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  void handleSessionExpired() {
    _tokens = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = 'Сесія завершилась. Увійдіть повторно.';
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await tokenStorage.clearTokens();
    dioClient.clearCache();
    _tokens = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}