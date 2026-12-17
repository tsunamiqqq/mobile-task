import 'package:flutter/foundation.dart';

import '../../../core/error/app_exception.dart';
import '../data/auth_repository.dart';
import '../data/user_model.dart';

enum AuthStatus { initial, checking, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({required this._authRepository});

  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _user != null;

  Future<void> checkAutoLogin() async {
    _status = AuthStatus.checking;
    _errorMessage = null;
    notifyListeners();

    try {
      final hasSession = await _authRepository.hasStoredSession();
      if (!hasSession) {
        _user = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      _user = await _authRepository.getCurrentUser();
      _status = AuthStatus.authenticated;
    } on AppException catch (error) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      if (error.statusCode == 401) {
        await _authRepository.logout();
      }
    } catch (_) {
      _user = null;
      _status = AuthStatus.unauthenticated;
    }

    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authRepository.login(
        username: username,
        password: password,
      );
      _status = AuthStatus.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppException catch (error) {
      _errorMessage = error.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Неочікувана помилка під час входу. Спробуйте ще раз.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> refreshToken() async {
    try {
      await _authRepository.refreshSession();
      return null;
    } on AppException catch (error) {
      return error.message;
    } catch (_) {
      return 'Не вдалося оновити сесію.';
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authRepository.logout();
    _user = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    notifyListeners();
  }

  void handleSessionExpired() {
    _user = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = 'Термін дії сесії завершився. Увійдіть повторно.';
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}