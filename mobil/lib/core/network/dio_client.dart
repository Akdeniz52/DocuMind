import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import 'auth_interceptor.dart';

/// Builds and exposes a single Dio instance shared by every service so the
/// auth interceptor (and any future cross-cutting concerns) only attach once.
class DioClient {
  DioClient({Future<void> Function()? onUnauthorized}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(minutes: 5),
        headers: {'Accept': 'application/json'},
        followRedirects: true,
      ),
    );

    _dio.interceptors
        .add(AuthInterceptor(onUnauthorized: onUnauthorized));
  }

  late final Dio _dio;

  Dio get dio => _dio;
}
