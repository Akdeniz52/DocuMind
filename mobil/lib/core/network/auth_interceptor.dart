import 'package:dio/dio.dart';

import '../utils/token_manager.dart';

/// Adds the Bearer token to outgoing requests and triggers a global logout
/// callback whenever the backend rejects the token with a 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({this.onUnauthorized});

  /// Invoked once per 401 response so the auth provider / router can react.
  final Future<void> Function()? onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await TokenManager.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      await TokenManager.deleteToken();
      if (onUnauthorized != null) {
        await onUnauthorized!.call();
      }
    }
    handler.next(err);
  }
}
