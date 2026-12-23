import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../cubits/auth_cubit.dart';
import '../services/native_feature_service.dart';

class ProfileNativePage extends StatefulWidget {
  final String username;
  final String maskedToken;
  final NativeFeatureService nativeService;

  const ProfileNativePage({
    super.key,
    required this.username,
    required this.maskedToken,
    required this.nativeService,
  });

  @override
  State<ProfileNativePage> createState() => _ProfileNativePageState();
}

class _ProfileNativePageState extends State<ProfileNativePage> {
  File? _photoFile;
  Position? _position;
  DateTime? _locationTime;
  DateTime? _submittedAt;

  bool _loadingPhoto = false;
  bool _loadingLocation = false;
  bool _simulatingExpired = false;

  String? _photoError;
  bool _photoPermanentlyDenied = false;

  String? _locationError;
  bool _locationPermanentlyDenied = false;
  bool _locationServiceDisabled = false;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$d/$mo/$y $h:$mi:$s';
  }

  Future<void> _pickPhoto({required bool fromCamera}) async {
    setState(() {
      _loadingPhoto = true;
      _photoError = null;
      _photoPermanentlyDenied = false;
    });

    try {
      final file = await widget.nativeService.capturePhoto(
        fromCamera: fromCamera,
      );
      if (!mounted) return;
      if (file != null) {
        setState(() {
          _photoFile = file;
          _submittedAt = null;
        });
      }
    } on NativePermissionException catch (e) {
      if (!mounted) return;
      setState(() {
        _photoError = e.message;
        _photoPermanentlyDenied = e.permanentlyDenied;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _photoError = 'Gagal mengambil foto: $e';
      });
    } finally {
      if (mounted) setState(() => _loadingPhoto = false);
    }
  }

  Future<void> _fetchLocation() async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
      _locationPermanentlyDenied = false;
      _locationServiceDisabled = false;
    });

    try {
      final pos = await widget.nativeService.getCurrentCoordinates();
      if (!mounted) return;
      setState(() {
        _position = pos;
        _locationTime = DateTime.now();
        _submittedAt = null;
      });
    } on NativePermissionException catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = e.message;
        _locationPermanentlyDenied = e.permanentlyDenied;
        _locationServiceDisabled = e.serviceDisabled;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = 'Gagal mendapatkan lokasi GPS: $e';
      });
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _submitAttendance() {
    if (_photoFile == null || _position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lengkapi foto bukti lapangan dan titik koordinat GPS terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    setState(() => _submittedAt = DateTime.now());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Presensi & verifikasi lapangan berhasil direkam!'),
      ),
    );
  }

  Future<void> _simulateExpired() async {
    setState(() => _simulatingExpired = true);
    await context.read<AuthCubit>().simulateExpiredSession();
    if (mounted) setState(() => _simulatingExpired = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Lapangan'),
        backgroundColor: Colors.indigo.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => context.read<AuthCubit>().logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.indigo.shade100,
                child: Icon(Icons.person, color: Colors.indigo.shade800),
              ),
              title: Text(
                widget.username,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('JWT tersimpan: ${widget.maskedToken}'),
              trailing: Chip(
                label: const Text('Aktif'),
                backgroundColor: Colors.green.shade100,
                labelStyle: TextStyle(color: Colors.green.shade900),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.camera_alt_outlined),
                      SizedBox(width: 8),
                      Text(
                        '1. Foto Bukti Lapangan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_photoFile != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        _photoFile!,
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text('Belum ada foto bukti lapangan'),
                      ),
                    ),
                  if (_photoError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _photoError!,
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                    if (_photoPermanentlyDenied)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: openAppSettings,
                          child: const Text('Buka Pengaturan Aplikasi'),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _loadingPhoto
                              ? null
                              : () => _pickPhoto(fromCamera: true),
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('Ambil Kamera'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loadingPhoto
                              ? null
                              : () => _pickPhoto(fromCamera: false),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Galeri'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on_outlined),
                      SizedBox(width: 8),
                      Text(
                        '2. Koordinat Lokasi GPS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_loadingLocation)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_position != null) ...[
                    Text('Latitude  : ${_position!.latitude.toStringAsFixed(6)}'),
                    Text('Longitude : ${_position!.longitude.toStringAsFixed(6)}'),
                    Text(
                      'Akurasi   : ±${_position!.accuracy.toStringAsFixed(1)} meter',
                    ),
                    if (_locationTime != null)
                      Text('Waktu     : ${_formatDateTime(_locationTime!)}'),
                  ] else
                    const Text('Koordinat GPS belum tersedia.'),
                  if (_locationError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _locationError!,
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                    if (_locationServiceDisabled)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: Geolocator.openLocationSettings,
                          child: const Text('Aktifkan GPS di Pengaturan'),
                        ),
                      )
                    else if (_locationPermanentlyDenied)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: openAppSettings,
                          child: const Text('Buka Pengaturan Aplikasi'),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _loadingLocation ? null : _fetchLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Perbarui Titik GPS'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _submitAttendance,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Simpan Verifikasi Presensi'),
          ),
          if (_submittedAt != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Text(
                'Presensi terverifikasi pada ${_formatDateTime(_submittedAt!)}.',
                style: TextStyle(
                  color: Colors.green.shade900,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            color: Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '3. Pengujian Session Management (HTTP 401)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mengirim request terproteksi lewat AuthInterceptor lalu menerima '
                    'HTTP 401 sehingga token terhapus otomatis dan diarahkan ke Login.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _simulatingExpired ? null : _simulateExpired,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.orange.shade800,
                    ),
                    icon: const Icon(Icons.security_update_warning),
                    label: Text(
                      _simulatingExpired
                          ? 'Memproses...'
                          : 'Simulasi Token Expired (401)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.read<AuthCubit>().logout(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
