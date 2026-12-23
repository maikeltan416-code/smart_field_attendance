import 'package:dio/dio.dart';
import '../core/secure_storage_service.dart';

class AuthRepository {
  final Dio _dio;
  final SecureStorageService _storage;

  AuthRepository(this._dio, this._storage);

  Future<void> login(String username, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {'username': username, 'password': password},
    );

    final data = response.data;
    final token = data is Map ? data['token']?.toString() : null;

    if (token == null || token.isEmpty) {
      throw Exception('Token otentikasi tidak ditemukan pada respon server.');
    }

    await _storage.saveSession(token: token, username: username);
  }

  Future<String?> checkActiveSession() async {
    final token = await _storage.getToken();
    if (token != null && token.isNotEmpty) {
      return await _storage.getUsername() ?? 'Pengguna Terotentikasi';
    }
    return null;
  }

  Future<String> getMaskedToken() => _storage.getMaskedToken();

  Future<void> triggerProtectedSessionCheck() async {
    await _dio.get('/mock/protected-check');
  }

  Future<void> logout() => _storage.clearSession();
}
