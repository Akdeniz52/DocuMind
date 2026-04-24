import 'package:flutter/foundation.dart';

import '../core/utils/helpers.dart';
import '../core/utils/token_manager.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

/// Tracks the authenticated user and exposes login/register/logout actions.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService);

  final AuthService _authService;

  User? _currentUser;
  bool _isLoading = false;
  bool _isBootstrapping = true;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  /// True until the splash flow finishes deciding whether the saved token is
  /// still valid. The router uses it to keep redirects predictable.
  bool get isBootstrapping => _isBootstrapping;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Called once on startup. Loads the current user if a saved token works.
  Future<void> bootstrap() async {
    final token = await TokenManager.getToken();
    if (token == null || token.isEmpty) {
      _isBootstrapping = false;
      notifyListeners();
      return;
    }

    try {
      _currentUser = await _authService.getMe();
    } catch (_) {
      // Interceptor already cleared the token on 401; nothing else to do.
      _currentUser = null;
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final result = await _authService.login(email, password);
      await TokenManager.saveToken(result.token);
      _currentUser = result.user;
    } catch (e) {
      throw Exception(dioErrorToMessage(e));
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register(
    String fullName,
    String email,
    String password,
  ) async {
    _setLoading(true);
    try {
      await _authService.register(fullName, email, password);
    } catch (e) {
      throw Exception(dioErrorToMessage(e));
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await TokenManager.deleteToken();
    _currentUser = null;
    notifyListeners();
  }

  /// Triggered by the auth interceptor when the backend returns 401 mid-flight.
  Future<void> handleUnauthorized() async {
    if (_currentUser != null) {
      _currentUser = null;
      notifyListeners();
    }
  }
}
