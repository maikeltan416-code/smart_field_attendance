import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'auth_interceptor.dart';
import 'secure_storage_service.dart';

/// Adapter pembungkus agar tombol "Simulasi Token Expired (401)" benar-benar
/// melewati AuthInterceptor.onRequest (injeksi Bearer Token) lalu menerima
/// respons HTTP 401 nyata yang ditangani oleh AuthInterceptor.onError.
class _SessionExpiryAdapter implements HttpClientAdapter {
  final HttpClientAdapter _delegate;

  _SessionExpiryAdapter(this._delegate);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('/mock/protected-check')) {
      return ResponseBody.fromString(
        '{"message":"Unauthorized - Token Expired"}',
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return _delegate.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _delegate.close(force: force);
}

class DioClient {
  late final Dio _dio;
  VoidCallback? _onSessionExpired;

  DioClient({required SecureStorageService storageService}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://fakestoreapi.com',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.httpClientAdapter = _SessionExpiryAdapter(_dio.httpClientAdapter);
    _dio.interceptors.add(
      AuthInterceptor(
        storageService: storageService,
        onSessionExpired: () => _onSessionExpired?.call(),
      ),
    );
  }

  Dio get dio => _dio;

  void setOnSessionExpired(VoidCallback callback) {
    _onSessionExpired = callback;
  }
}
