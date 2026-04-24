import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralised API endpoint paths and base URL resolution.
class ApiConstants {
  ApiConstants._();

  /// Reads API_BASE_URL from .env, falling back to the Android emulator
  /// loopback for the dev backend.
  static String get baseUrl {
    final value = dotenv.maybeGet('API_BASE_URL');
    if (value == null || value.isEmpty) {
      return 'http://10.0.2.2:5278';
    }
    return value;
  }

  // Auth
  static const String authLogin = '/api/auth/login';
  static const String authRegister = '/api/auth/register';
  static const String authMe = '/api/auth/me';

  // Documents
  static const String documents = '/api/documents';
  static const String documentUpload = '/api/documents/upload';
  static const String documentSearch = '/api/documents/search';

  static String documentById(String id) => '/api/documents/$id';
}
