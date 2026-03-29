import 'package:flutter/foundation.dart';

import 'app_user.dart';
import 'auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthService? service}) : _service = service ?? AuthService();

  final AuthService _service;

  AppUser? _currentUser;
  bool _loading = false;
  String? _error;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;

  Future<void> restoreSession() async {
    _setLoading(true);
    try {
      _currentUser = await _service.getSavedUser();
      _error = null;
    } catch (_) {
      _error = 'Không thể khôi phục phiên đăng nhập';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _currentUser = await _service.login(
        username: username,
        password: password,
      );
      _error = null;
      return true;
    } catch (e) {
      _error = _cleanMessage(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      await _service.register(
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
      );
      _error = null;
      return true;
    } catch (e) {
      _error = _cleanMessage(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<AppUser?> fetchCurrentProfile() async {
    final token = _currentUser?.accessToken;
    if (token == null || token.isEmpty) {
      return _currentUser;
    }

    try {
      final profile = await _service.fetchCurrentProfile(token);
      if (profile != null) {
        _currentUser = AppUser(
          id: profile.id,
          username: profile.username,
          firstName: profile.firstName,
          lastName: profile.lastName,
          email: profile.email,
          image: profile.image,
          accessToken: token,
          refreshToken: _currentUser?.refreshToken,
          isLocal: _currentUser?.isLocal ?? false,
        );
        await _service.saveCurrentUser(_currentUser!);
        notifyListeners();
      }
    } catch (_) {
      return _currentUser;
    }

    return _currentUser;
  }

  Future<void> logout() async {
    await _service.logout();
    _currentUser = null;
    _error = null;
    notifyListeners();
  }

  String _cleanMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '').trim();
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }
}
