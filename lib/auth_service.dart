import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_user.dart';

class AuthService {
  AuthService({Dio? dio}) : _dio = dio ?? Dio(BaseOptions(baseUrl: _baseUrl));

  static const String _baseUrl = 'https://dummyjson.com';
  static const String _currentUserKey = 'current_user';
  static const String _localAccountsKey = 'local_registered_accounts';

  final Dio _dio;

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final localUser = await _tryLocalLogin(
      username: username,
      password: password,
    );

    if (localUser != null) {
      await _saveCurrentUser(localUser);
      return localUser;
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'username': username, 'password': password, 'expiresInMins': 60},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Không nhận được dữ liệu đăng nhập');
      }

      final user = AppUser.fromJson(data).copyWith(isLocal: false);
      await _saveCurrentUser(user);
      return user;
    } on DioException catch (e) {
      throw Exception(_mapDioLoginError(e));
    } catch (_) {
      throw Exception('Đăng nhập thất bại');
    }
  }

  String _mapDioLoginError(DioException e) {
    final statusCode = e.response?.statusCode;

    if (statusCode == 400 || statusCode == 401) {
      return 'Sai tên đăng nhập hoặc mật khẩu';
    }

    if (statusCode == 404) {
      return 'Không tìm thấy tài khoản';
    }

    return 'Không thể kết nối đến máy chủ';
  }

  Future<AppUser> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _getLocalAccounts();

    final usernameExists = accounts.any(
      (item) =>
          (item['username'] as String? ?? '').toLowerCase() ==
          username.toLowerCase(),
    );
    if (usernameExists) {
      throw Exception('Tên đăng nhập đã tồn tại');
    }

    final emailExists = accounts.any(
      (item) =>
          (item['email'] as String? ?? '').toLowerCase() == email.toLowerCase(),
    );
    if (emailExists) {
      throw Exception('Email đã tồn tại');
    }

    AppUser user;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/users/add',
        data: {
          'username': username,
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'password': password,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final data = response.data ?? <String, dynamic>{};
      user = AppUser.fromJson({
        'id': data['id'] ?? DateTime.now().millisecondsSinceEpoch,
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'image': data['image'],
        'isLocal': true,
      });
    } catch (_) {
      user = AppUser(
        id: DateTime.now().millisecondsSinceEpoch,
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        isLocal: true,
      );
    }

    accounts.add({
      'username': username,
      'email': email,
      'password': password,
      'user': user.toJson(),
    });

    await prefs.setString(_localAccountsKey, jsonEncode(accounts));
    return user;
  }

  Future<AppUser?> fetchCurrentProfile(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/auth/me',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    final data = response.data;
    if (data == null) {
      return null;
    }

    return AppUser.fromJson(data);
  }

  Future<AppUser?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_currentUserKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return null;
    }

    return AppUser.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> saveCurrentUser(AppUser user) async {
    await _saveCurrentUser(user);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  Future<void> _saveCurrentUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, jsonEncode(user.toJson()));
  }

  Future<AppUser?> _tryLocalLogin({
    required String username,
    required String password,
  }) async {
    final accounts = await _getLocalAccounts();

    for (final item in accounts) {
      final savedUsername = (item['username'] as String? ?? '')
          .trim()
          .toLowerCase();
      if (savedUsername != username.trim().toLowerCase()) {
        continue;
      }

      final savedPassword = item['password'] as String? ?? '';
      if (savedPassword != password) {
        throw Exception('Sai mật khẩu');
      }

      final rawUser = item['user'];
      if (rawUser is! Map) {
        throw Exception('Dữ liệu tài khoản local bị lỗi');
      }

      return AppUser.fromJson(
        Map<String, dynamic>.from(rawUser),
      ).copyWith(isLocal: true);
    }

    return null;
  }

  Future<List<Map<String, dynamic>>> _getLocalAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localAccountsKey);

    if (raw == null || raw.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return <Map<String, dynamic>>[];
    }

    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
