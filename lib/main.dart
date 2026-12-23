import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/dio_client.dart';
import 'core/secure_storage_service.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'pages/biometric_lock_page.dart';
import 'pages/login_page.dart';
import 'pages/profile_native_page.dart';
import 'repositories/auth_repository.dart';
import 'services/native_feature_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = SecureStorageService();
  final dioClient = DioClient(storageService: storageService);
  final nativeService = NativeFeatureService();
  final authRepository = AuthRepository(dioClient.dio, storageService);
  final authCubit = AuthCubit(authRepository, nativeService);

  dioClient.setOnSessionExpired(authCubit.handleSessionExpired);

  runApp(
    SmartPresensiApp(
      authCubit: authCubit,
      nativeService: nativeService,
    ),
  );
}

class SmartPresensiApp extends StatelessWidget {
  final AuthCubit authCubit;
  final NativeFeatureService nativeService;

  const SmartPresensiApp({
    super.key,
    required this.authCubit,
    required this.nativeService,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => authCubit..checkSession(),
      child: MaterialApp(
        title: 'Smart Presensi',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: _AuthGate(nativeService: nativeService),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  final NativeFeatureService nativeService;

  const _AuthGate({required this.nativeService});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        return switch (state) {
          AuthInitial() || AuthLoading() => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          AuthBiometricRequired(
            :final username,
            :final message,
            :final isVerifying,
          ) =>
            BiometricLockPage(
              username: username,
              message: message,
              isVerifying: isVerifying,
            ),
          AuthAuthenticated(:final username, :final maskedToken) =>
            ProfileNativePage(
              username: username,
              maskedToken: maskedToken,
              nativeService: nativeService,
            ),
          AuthUnauthenticated(:final message) => LoginPage(message: message),
        };
      },
    );
  }
}
