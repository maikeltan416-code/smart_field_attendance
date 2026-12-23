# Smart Field Attendance & Asset App (Smart Presensi)

Tugas Individual 07 — Pemrograman Perangkat Bergerak (Flutter)  
Program Studi D4 Teknologi Rekayasa Perangkat Lunak, Politeknik Negeri Batam

- **Nama:** Maikel Trosten Aurelio Naibaho
- **NIM:** 4342511016
- **GitHub:** https://github.com/maikeltan416-code/smart-presensi-flutter
- **Application ID:** `id.ac.polibatam.smart_field_attendance`

---

## Fitur Utama (Pendekatan IPO)

1. **Autentikasi JWT & Auto-Login (`FlutterSecureStorage`)**
   - Login ke endpoint `POST https://fakestoreapi.com/auth/login`.
   - Kredensial uji FakeStore API: `username: mor_2314`, `password: 83r5^_`.
   - Token JWT disimpan terenkripsi menggunakan `EncryptedSharedPreferences` (Android Keystore) / Keychain (iOS).
   - Validasi form username & password tidak boleh kosong.

2. **Auth Interceptor & Simulasi HTTP 401**
   - `AuthInterceptor` menyisipkan header `Authorization: Bearer <token>` secara otomatis pada seluruh request terproteksi (log debug dibungkus `kDebugMode`).
   - Tombol **Simulasi Token Expired (401)** mengirim request ke `/mock/protected-check` melewati `AuthInterceptor.onRequest`, menerima respons HTTP `401`, menghapus sesi di `FlutterSecureStorage`, dan mengarahkan pengguna kembali ke halaman Login dengan pesan `"Sesi berakhir. Silakan login kembali."`.

3. **Integrasi Fitur Native (Kamera, GPS, & Biometric App Lock)**
   - **Kamera / Galeri (`image_picker` + `permission_handler`)**: preview foto bukti lapangan dengan kompresi otomatis (`maxWidth: 1080`, `imageQuality: 80`) dan penanganan izin ditolak / ditolak permanen.
   - **Lokasi GPS (`geolocator`)**: menampilkan Latitude, Longitude, akurasi meter, waktu pengambilan, serta tombol pintas ke Pengaturan jika GPS mati atau izin ditolak permanen.
   - **Biometric App Lock (`local_auth`)**: saat auto-login terdeteksi, akses ke dashboard ditahan oleh `BiometricLockPage` hingga verifikasi sidik jari, FaceID, atau PIN perangkat berhasil.

4. **Finalisasi Rilis**
   - Nama aplikasi: **Smart Presensi**
   - Ikon launcher kustom sudah tersedia di `assets/icon/app_icon.png` dan `android/app/src/main/res/mipmap-*/ic_launcher.png`.
   - `debugShowCheckedModeBanner: false`.

---

## Cara Menjalankan di Android Studio (Windows)

1. **Ekstrak arsip ZIP** ke folder lokal (misalnya `C:\src\smart_field_attendance`), lalu buka folder tersebut di **Android Studio**.
2. **Buka Terminal** di Android Studio dan lengkapi file wrapper Gradle sesuai versi Flutter yang terinstal (tidak akan menimpa kode `lib/`, `pubspec.yaml`, `AndroidManifest.xml`, `build.gradle.kts`, maupun `MainActivity.kt` yang sudah ada):
   ```bash
   flutter create . --platforms=android --org id.ac.polibatam
   ```
3. **Install dependencies & generate adaptive launcher icon**:
   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   ```
4. **Cek kualitas kode & unit test**:
   ```bash
   flutter analyze
   flutter test
   ```
5. **Uji di perangkat fisik (Redmi Note 13 5G via USB Debugging)**:
   - Pastikan **USB Debugging**, **GPS**, dan **kunci layar (sidik jari atau PIN)** aktif di HP.
   ```bash
   flutter run
   ```
6. **Build APK Release (dengan obfuscation)**:
   ```bash
   flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
   ```
   Berkas APK hasil kompilasi berada di:
   `build/app/outputs/flutter-apk/app-release.apk`

---

## Panduan Video Demonstrasi (Maksimal 10 Menit)

Urutan skenario yang perlu direkam sesuai rubrik penilaian:
1. Buka aplikasi rilis (**Smart Presensi**) di perangkat Android dan tunjukkan ikon kustom serta tidak adanya banner `DEBUG`.
2. Uji validasi form kosong, lalu login dengan `mor_2314` / `83r5^_`.
3. Tutup paksa aplikasi (*kill app* dari Recent Apps), buka kembali → tunjukkan proses **Auto-Login** yang terkunci oleh layar **Biometrik / PIN**, lalu buka kunci hingga masuk dashboard.
4. Uji **Kamera** (ambil foto bukti) dan **GPS** (tampilkan Latitude, Longitude, akurasi meter); boleh perlihatkan juga perilaku ramah pengguna jika izin ditolak (tidak force close).
5. Tekan tombol **Simulasi Token Expired (401)** → tunjukkan redirect otomatis ke halaman Login dengan pesan `"Sesi berakhir. Silakan login kembali."`.
6. Tunjukkan singkat struktur kode inti (`secure_storage_service.dart`, `auth_interceptor.dart`, `native_feature_service.dart`, `auth_cubit.dart`).

---

## Upload ke GitHub

```bash
git init
git add .
git commit -m "feat: smart field attendance auth secure storage native features"
git branch -M main
git remote add origin https://github.com/maikeltan416-code/smart-presensi-flutter.git
git push -u origin main
```

---

## Catatan Konfigurasi iOS (Opsional)

Jika proyek nantinya dijalankan di macOS/iOS, tambahkan kunci berikut pada `ios/Runner/Info.plist`:
- `NSCameraUsageDescription`: Diperlukan untuk mengambil foto bukti presensi lapangan.
- `NSPhotoLibraryUsageDescription`: Diperlukan untuk memilih foto bukti dari galeri.
- `NSLocationWhenInUseUsageDescription`: Diperlukan untuk merekam titik koordinat GPS presensi.
- `NSFaceIDUsageDescription`: Diperlukan untuk membuka kunci sesi aplikasi menggunakan Face ID.
