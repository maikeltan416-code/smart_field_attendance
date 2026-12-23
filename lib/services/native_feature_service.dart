import 'dart:io';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';

class NativePermissionException implements Exception {
  final String message;
  final bool permanentlyDenied;
  final bool serviceDisabled;

  const NativePermissionException(
    this.message, {
    this.permanentlyDenied = false,
    this.serviceDisabled = false,
  });

  @override
  String toString() => message;
}

class BiometricResult {
  final bool success;
  final String? message;

  const BiometricResult({required this.success, this.message});
}

class NativeFeatureService {
  final ImagePicker _picker = ImagePicker();
  final LocalAuthentication _localAuth = LocalAuthentication();

  /// 1. Fitur Native Kamera / Galeri dengan pemeriksaan runtime permission
  Future<File?> capturePhoto({bool fromCamera = true}) async {
    if (fromCamera) {
      PermissionStatus status = await Permission.camera.status;
      if (status.isDenied) {
        status = await Permission.camera.request();
      }
      if (status.isPermanentlyDenied) {
        throw const NativePermissionException(
          'Izin kamera ditolak permanen. Buka Pengaturan Aplikasi untuk mengizinkan.',
          permanentlyDenied: true,
        );
      }
      if (!status.isGranted) {
        throw const NativePermissionException(
          'Izin akses kamera ditolak oleh pengguna.',
        );
      }
    }

    final XFile? pickedFile = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 80, // Kompresi otomatis agar hemat ruang & bandwidth
    );

    if (pickedFile == null) return null;
    return File(pickedFile.path);
  }

  /// 2. Fitur Native Geolocation (GPS) dengan validasi layanan & permission lengkap
  Future<Position> getCurrentCoordinates() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const NativePermissionException(
        'Layanan GPS pada perangkat nonaktif. Silakan aktifkan GPS.',
        serviceDisabled: true,
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const NativePermissionException(
          'Izin akses lokasi ditolak oleh pengguna.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const NativePermissionException(
        'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengizinkan.',
        permanentlyDenied: true,
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// 3. Fitur Native Biometrik / PIN perangkat saat auto-login
  Future<BiometricResult> authenticateBiometric() async {
    try {
      final bool isSupported = await _localAuth.isDeviceSupported();
      final bool canCheck = await _localAuth.canCheckBiometrics;

      if (!isSupported && !canCheck) {
        return const BiometricResult(
          success: false,
          message:
              'Perangkat belum mengaktifkan sidik jari, FaceID, atau PIN layar. '
              'Aktifkan kunci layar di Pengaturan terlebih dahulu.',
        );
      }

      final bool authenticated = await _localAuth.authenticate(
        localizedReason:
            'Verifikasi identitas Anda untuk membuka sesi Smart Presensi',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // tetap mendukung fallback PIN/pola perangkat
        ),
      );

      if (!authenticated) {
        return const BiometricResult(
          success: false,
          message:
              'Verifikasi biometrik/PIN dibatalkan atau gagal. Akses ditahan.',
        );
      }

      return const BiometricResult(success: true);
    } on PlatformException catch (e) {
      return BiometricResult(
        success: false,
        message: 'Verifikasi gagal (${e.code}): ${e.message ?? 'Coba lagi.'}',
      );
    }
  }
}
