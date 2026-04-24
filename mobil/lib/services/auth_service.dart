import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../models/user.dart';

/// Result of a successful login or register call: { token, user }.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final User user;
}

/// Wraps the auth-related backend endpoints. The shared Dio instance already
/// injects the bearer token and handles 401-driven logout.
class AuthService {
  AuthService(this._dio);

  final Dio _dio;

  Future<AuthResult> login(String email, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiConstants.authLogin,
      data: {'email': email, 'password': password},
    );
    return _parseAuth(response.data);
  }

  Future<AuthResult> register(
    String fullName,
    String email,
    String password,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiConstants.authRegister,
      data: {
        'fullName': fullName,
        'email': email,
        'password': password,
      },
    );
    return _parseAuth(response.data);
  }

  Future<User> getMe() async {
    final response =
        await _dio.get<Map<String, dynamic>>(ApiConstants.authMe);
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Kullanıcı bilgileri alınamadı.');
    }
    return User.fromJson(data);
  }

  AuthResult _parseAuth(Map<String, dynamic>? body) {
    final data = body?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Sunucu yanıtı boş.');
    }
    final token = data['token']?.toString() ?? '';
    final userJson = data['user'] as Map<String, dynamic>?;
    if (token.isEmpty || userJson == null) {
      throw Exception('Geçersiz sunucu yanıtı.');
    }
    return AuthResult(token: token, user: User.fromJson(userJson));
  }
}
