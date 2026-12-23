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

