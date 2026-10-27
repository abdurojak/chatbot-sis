# SIS Mobile Release Readiness Design

## Tujuan

Menyiapkan aplikasi **SIS Universitas Trisakti** untuk proses rilis Android dan iOS tanpa mengubah fitur, alur bisnis, atau pekerjaan lokal yang sedang berlangsung. Identitas aplikasi resmi untuk kedua platform adalah `id.ac.trisakti.sis.mobile`.

## Ruang Lingkup

Perubahan hanya mencakup konfigurasi platform, dependency native iOS, release signing Android, metadata aplikasi, dan verifikasi build. Perubahan UI, API, model, serta fitur yang sedang dikerjakan tidak termasuk dalam pekerjaan ini.

## Identitas Aplikasi

- Nama tampilan: **SIS Universitas Trisakti**.
- Android `applicationId` dan `namespace`: `id.ac.trisakti.sis.mobile`.
- iOS Runner bundle identifier: `id.ac.trisakti.sis.mobile`.
- iOS test bundle identifier: turunan unik dari bundle utama, `id.ac.trisakti.sis.mobile.RunnerTests`.
- Versi tetap mengikuti `version` di `pubspec.yaml`; build number harus dinaikkan sebelum setiap unggahan berikutnya ke store.

## iOS 15

- Minimum deployment target ditetapkan ke iOS 15.0 pada project Xcode dan metadata Flutter framework.
- Dependency manager native iOS harus tersedia dan konsisten dengan plugin Flutter yang digunakan.
- Karena Swift Package Manager tidak aktif, proyek menggunakan CocoaPods melalui `ios/Podfile`.
- Podfile menetapkan platform iOS 15.0 dan mengikuti integrasi plugin Flutter standar.
- Deskripsi izin kamera, galeri, dan Face ID yang sudah ada dipertahankan.
- Signing team dan provisioning profile tidak disimpan di repository; pemilik akun Apple memilih team dan automatic signing di Xcode pada Mac.

## Android

- Android memakai identitas resmi, nama tampilan resmi, compile SDK dan target SDK yang memenuhi persyaratan Google Play saat ini.
- Release build tidak boleh memakai debug signing.
- Konfigurasi signing membaca rahasia dari `android/key.properties` dan upload keystore lokal yang tidak masuk Git.
- Build release berhenti dengan pesan yang jelas apabila konfigurasi signing belum lengkap.
- Google Play App Signing tetap digunakan; tim menyimpan upload key secara aman dan terpisah dari repository.
- Izin INTERNET, CAMERA, dan USE_BIOMETRIC dipertahankan karena dipakai aplikasi.

## Perlindungan Pekerjaan Lokal

Repository saat ini memiliki perubahan lokal dan file baru yang bukan bagian dari pekerjaan release readiness. Perubahan tersebut tidak dihapus, ditimpa, atau dicampurkan ke commit konfigurasi rilis. Hanya berkas yang relevan dengan pekerjaan ini yang dimasukkan ke commit.

## Verifikasi

Pada Windows, gerbang verifikasi yang wajib dijalankan adalah:

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. `flutter build appbundle --release`
5. Pemeriksaan package name, versi, dan sertifikat penanda tangan artefak Android.

Build iOS tidak dapat divalidasi penuh di Windows. Setelah perubahan di-push, verifikasi final di Mac adalah:

1. `flutter clean`
2. `flutter pub get`
3. `cd ios && pod install --repo-update`
4. Membuka `Runner.xcworkspace`, memilih Apple Development Team, dan memastikan automatic signing aktif.
5. `flutter build ios --release` atau Archive dari Xcode.

Build dianggap belum siap dikirim ke App Store jika langkah Mac gagal, signing belum dipilih, atau bundle ID belum terdaftar pada Apple Developer.

## Hasil Akhir

- Source Android dan iOS memakai identitas resmi yang sama.
- iOS mendukung perangkat mulai iOS 15.
- Android menghasilkan AAB release yang ditandatangani upload key, bukan debug key.
- Proyek iOS memiliki integrasi dependency native yang lengkap untuk diuji di Mac.
- Seluruh perubahan terverifikasi, di-commit secara terpisah, lalu di-push ke GitHub.
