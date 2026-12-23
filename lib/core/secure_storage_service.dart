import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _tokenKey = 'jwt_access_token';
  static const _userKey = 'authenticated_username';

  // Menggunakan EncryptedSharedPreferences pada Android (Keystore) & Keychain pada iOS
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  Future<void> saveSession({
    required String token,
    required String username,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: username);
  }

  Future<String?> getToken() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<String?> getUsername() async {
    try {
      return await _storage.read(key: _userKey);
    } catch (_) {
      return null;
    }
  }

  Future<String> getMaskedToken() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return '-';
    if (token.length <= 12) return '****';
    return '${token.substring(0, 6)}...${token.substring(token.length - 4)}';
  }

  Future<void> clearSession() async {
    try {
      await _storage.deleteAll();
    } catch (_) {
      // Abaikan error keystore lama saat penghapusan sesi
    }
  }
}
