import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_field_attendance/core/auth_interceptor.dart';
import 'package:smart_field_attendance/core/secure_storage_service.dart';
import 'package:smart_field_attendance/cubits/auth_cubit.dart';
import 'package:smart_field_attendance/pages/login_page.dart';
import 'package:smart_field_attendance/repositories/auth_repository.dart';
import 'package:smart_field_attendance/services/native_feature_service.dart';

class _InMemorySecureStorage implements SecureStorageService {
  String? _token;
  String? _username;
  bool clearCalled = false;

  _InMemorySecureStorage({String? token, String? username})
      : _token = token,
        _username = username;

  @override
  Future<void> clearSession() async {
    clearCalled = true;
    _token = null;
    _username = null;
  }

  @override
  Future<String> getMaskedToken() async {
    final t = _token;
    if (t == null || t.isEmpty) return '-';
    if (t.length <= 12) return '****';
    return '${t.substring(0, 6)}...${t.substring(t.length - 4)}';
  }

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<String?> getUsername() async => _username;

  @override
  Future<void> saveSession({
    required String token,
    required String username,
  }) async {
    _token = token;
    _username = username;
  }
}

class _StubAdapter implements HttpClientAdapter {
  final int statusCode;
  final Map<String, dynamic> capturedHeaders = {};

  _StubAdapter(this.statusCode);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedHeaders
      ..clear()
      ..addAll(options.headers);
    return ResponseBody.fromString(
      statusCode == 401 ? '{"message":"Unauthorized"}' : '{"ok":true}',
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('AuthInterceptor menyisipkan Bearer token dan menangani HTTP 401', () async {
    final storage = _InMemorySecureStorage(
      token: 'jwt_sample_token_1234567890',
      username: 'mor_2314',
    );
    var sessionExpiredCalled = false;
    final adapter = _StubAdapter(401);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(
          storageService: storage,
          onSessionExpired: () => sessionExpiredCalled = true,
        ),
      );

    await expectLater(
      () => dio.get('/mock/protected-check'),
      throwsA(isA<DioException>()),
    );

    expect(
      adapter.capturedHeaders['Authorization'],
      'Bearer jwt_sample_token_1234567890',
    );
    expect(storage.clearCalled, isTrue);
    expect(sessionExpiredCalled, isTrue);
    expect(await storage.getToken(), isNull);
  });

  test('AuthInterceptor melewati injeksi token & auto-logout pada /auth/login',
      () async {
    final storage = _InMemorySecureStorage(
      token: 'old_token_1234567890',
      username: 'mor_2314',
    );
    var sessionExpiredCalled = false;
    final adapter = _StubAdapter(401);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(
          storageService: storage,
          onSessionExpired: () => sessionExpiredCalled = true,
        ),
      );

    await expectLater(
      () => dio.post('/auth/login', data: {'username': 'x', 'password': 'y'}),
      throwsA(isA<DioException>()),
    );

    expect(adapter.capturedHeaders.containsKey('Authorization'), isFalse);
    expect(storage.clearCalled, isFalse);
    expect(sessionExpiredCalled, isFalse);
  });

  testWidgets('LoginPage memvalidasi input kosong', (tester) async {
    final storage = _InMemorySecureStorage();
    final repo = AuthRepository(Dio(), storage);
    final cubit = AuthCubit(repo, NativeFeatureService());

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const LoginPage(),
        ),
      ),
    );

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });
}
