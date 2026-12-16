# chatbot

## SIS Mobile Orang Tua

Academic Assistant bisa digunakan sebelum login. Untuk membuka data pribadi
mahasiswa, masuk dengan akun SIS berperan `OTW` dan verifikasi OTP. KRS, KHS,
SKPI, KPU, transkrip, tagihan, MBKM, dan wisuda tersedia untuk dilihat.

```sh
flutter pub get
flutter run -t lib/main_guardian.dart
flutter build apk --debug -t lib/main_guardian.dart
```

Di Android, target tersebut memakai ID `id.ac.trisakti.sis.mobile.guardian`
agar dapat dipasang berdampingan dengan SIS Mobile. Untuk rilis Android,
siapkan konfigurasi signing di `android/key.properties`.

Pengujian integrasi memerlukan akun uji `OTW` dengan akses OTP dan data
mahasiswa yang terhubung. Backend SIS harus membatasi akun wali ke data
mahasiswa yang terhubung dan menolak operasi perubahan data.

### iOS untuk TestFlight dan App Store

Daftarkan App ID `id.ac.trisakti.sis.mobile.guardian` di tim Apple Developer
Trisakti. Di App Store Connect, buat entri **SIS Mobile Orang Tua** dengan
bundle ID tersebut.

Di Mac, jalankan `flutter pub get` dan `pod install --project-directory=ios`.
Buka `ios/Runner.xcworkspace` di Xcode, pilih scheme `guardian`, lalu atur
team dan signing untuk konfigurasi `Debug-guardian`, `Profile-guardian`,
dan `Release-guardian` pada target Runner.

```sh
flutter run --flavor guardian -t lib/main_guardian.dart
flutter build ipa --release --flavor guardian -t lib/main_guardian.dart
```

Unggah IPA dari `build/ios/ipa/` melalui Transporter, atau distribusikan
archive dari `build/ios/archive/` melalui Xcode Organizer.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
