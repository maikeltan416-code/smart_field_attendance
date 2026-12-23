import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';

class BiometricLockPage extends StatelessWidget {
  final String username;
  final String? message;
  final bool isVerifying;

  const BiometricLockPage({
    super.key,
    required this.username,
    this.message,
    this.isVerifying = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.fingerprint_rounded,
                      size: 64,
                      color: Colors.indigo.shade700,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sesi Terkunci',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Auto-login terdeteksi untuk akun "$username". '
                      'Verifikasi sidik jari, FaceID, atau PIN perangkat untuk melanjutkan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (message != null && message!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: isVerifying
                          ? null
                          : () {
                              context
                                  .read<AuthCubit>()
                                  .authenticateWithBiometrics();
                            },
                      icon: isVerifying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.lock_open_rounded),
                      label: Text(
                        isVerifying
                            ? 'Memverifikasi...'
                            : 'Verifikasi Biometrik / PIN',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: isVerifying
                          ? null
                          : () {
                              context.read<AuthCubit>().logout(
                                    reason:
                                        'Sesi ditutup. Silakan login kembali.',
                                  );
                            },
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar / Ganti Akun'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
