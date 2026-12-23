import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'secure_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService _storageService;
  final VoidCallback onSessionExpired;

  AuthInterceptor({
    required SecureStorageService storageService,
    required this.onSessionExpired,
  }) : _storageService = storageService;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isLoginRequest = options.path.contains('/auth/login');
    String? token;

    if (!isLoginRequest) {
      token = await _storageService.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    if (kDebugMode) {
      debugPrint(
        '[AUTH HTTP ${options.method}] ${options.uri} | '
        'Token Attached: ${token != null && token.isNotEmpty}',
      );
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isLoginRequest = err.requestOptions.path.contains('/auth/login');

    if (!isLoginRequest && err.response?.statusCode == 401) {
      if (kDebugMode) {
        debugPrint(
          '[SESSION EXPIRED] HTTP 401 terdeteksi. Membersihkan sesi lokal...',
        );
      }
      await _storageService.clearSession();
      onSessionExpired();
    }

    handler.next(err);
  }
}
