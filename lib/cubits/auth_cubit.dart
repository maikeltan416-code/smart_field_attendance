import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../repositories/auth_repository.dart';
import '../services/native_feature_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repo;
  final NativeFeatureService _nativeService;
  String? _pendingUsername;
  bool _isAuthenticatingBiometric = false;

  AuthCubit(this._repo, this._nativeService) : super(const AuthInitial());

  Future<void> checkSession() async {
    emit(const AuthLoading());
    final user = await _repo.checkActiveSession();
    if (isClosed) return;

    if (user != null) {
      _pendingUsername = user;
      emit(AuthBiometricRequired(username: user));
      await authenticateWithBiometrics();
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> authenticateWithBiometrics() async {
    if (_isAuthenticatingBiometric) return;
    final user = _pendingUsername;
    if (user == null) {
      emit(const AuthUnauthenticated());
      return;
    }

    _isAuthenticatingBiometric = true;
    emit(AuthBiometricRequired(username: user, isVerifying: true));

    try {
      final result = await _nativeService.authenticateBiometric();
      if (isClosed) return;

      if (result.success) {
        final maskedToken = await _repo.getMaskedToken();
        if (isClosed) return;
        _pendingUsername = null;
        emit(AuthAuthenticated(username: user, maskedToken: maskedToken));
      } else {
        emit(
          AuthBiometricRequired(
            username: user,
            message: result.message,
          ),
        );
      }
    } finally {
      _isAuthenticatingBiometric = false;
    }
  }

  Future<void> login(String username, String password) async {
    final trimmedUsername = username.trim();
    emit(const AuthLoading());
    try {
      await _repo.login(trimmedUsername, password);
      final maskedToken = await _repo.getMaskedToken();
      if (isClosed) return;
      emit(
        AuthAuthenticated(
          username: trimmedUsername,
          maskedToken: maskedToken,
        ),
      );
    } on DioException catch (e) {
      if (isClosed) return;
      if (e.response?.statusCode == 401) {
        emit(
          const AuthUnauthenticated(
            message: 'Login gagal: Username atau password salah.',
          ),
        );
      } else {
        emit(
          const AuthUnauthenticated(
            message: 'Login gagal: Periksa kredensial atau koneksi internet.',
          ),
        );
      }
    } catch (_) {
      if (isClosed) return;
      emit(
        const AuthUnauthenticated(
          message: 'Terjadi kesalahan saat proses login.',
        ),
      );
    }
  }

  Future<void> simulateExpiredSession() async {
    try {
      await _repo.triggerProtectedSessionCheck();
    } on DioException {
      // HTTP 401 sudah ditangani otomatis oleh AuthInterceptor.onError
    }
  }

  void handleSessionExpired() {
    if (isClosed) return;
    _pendingUsername = null;
    if (state is AuthAuthenticated || state is AuthBiometricRequired) {
      emit(
        const AuthUnauthenticated(
          message: 'Sesi berakhir. Silakan login kembali.',
        ),
      );
    }
  }

  Future<void> logout({String? reason}) async {
    await _repo.logout();
    _pendingUsername = null;
    if (isClosed) return;
    emit(AuthUnauthenticated(message: reason));
  }
}
