# SIS Mobile Release Runbook

## Identitas rilis

- Nama aplikasi: **SIS Universitas Trisakti**
- Android application ID: `id.ac.trisakti.sis.mobile`
- iOS bundle ID: `id.ac.trisakti.sis.mobile`
- Minimum iOS: 15.0
- Android target SDK: mengikuti konfigurasi Flutter; artefak verifikasi pertama menargetkan API 36

Identitas tersebut permanen setelah aplikasi pertama kali didaftarkan ke store. Pastikan Google Play Console dan Apple Developer menggunakan nilai yang sama sebelum unggahan pertama.

## Android upload signing

Konfigurasi rahasia berada di `android/key.properties` dan upload keystore berada di luar repository. Keduanya tidak boleh di-commit, dilampirkan ke tiket, atau dikirim melalui chat.

Template tanpa rahasia tersedia di `android/key.properties.example`. Properti yang wajib terisi:

```properties
storePassword=
keyPassword=
keyAlias=upload
storeFile=
```

Fingerprint SHA-256 sertifikat upload SIS yang dibuat untuk rilis ini:

```text
B2:F4:E6:0D:CE:7E:DA:51:12:5F:E2:A5:95:38:90:02:5E:28:90:55:A2:30:3C:A9:DB:55:DA:6F:3E:70:18:A7
```

Simpan keystore dan kredensialnya secara terenkripsi di setidaknya dua lokasi institusional dengan penanggung jawab yang jelas. Kehilangan upload key akan membutuhkan proses reset upload key melalui Google Play.

## Build Android

Jalankan dari root proyek:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

Artefak yang diunggah:

```text
build/app/outputs/bundle/release/app-release.aab
```

Verifikasi sebelum unggah:

```powershell
keytool -printcert -jarfile .\build\app\outputs\bundle\release\app-release.aab
java -jar $env:BUNDLETOOL_JAR dump manifest --bundle=.\build\app\outputs\bundle\release\app-release.aab --xpath=/manifest/@package
java -jar $env:BUNDLETOOL_JAR dump manifest --bundle=.\build\app\outputs\bundle\release\app-release.aab --xpath=/manifest/@android:versionCode
java -jar $env:BUNDLETOOL_JAR dump manifest --bundle=.\build\app\outputs\bundle\release\app-release.aab --xpath=/manifest/@android:versionName
Get-FileHash -Algorithm SHA256 .\build\app\outputs\bundle\release\app-release.aab
```

Pastikan package persis `id.ac.trisakti.sis.mobile`, fingerprint penanda tangan cocok dengan fingerprint upload di atas, dan build number lebih tinggi daripada semua build yang pernah diunggah.

## Build iOS di Mac

Build dan Archive iOS tidak dapat dilakukan dari Windows. Setelah mengambil commit terbaru di Mac:

```bash
flutter clean
flutter pub get
cd ios
pod install --repo-update
cd ..
open ios/Runner.xcworkspace
```

Di Xcode:

1. Pilih target **Runner**.
2. Buka **Signing & Capabilities**.
3. Aktifkan **Automatically manage signing**.
4. Pilih Apple Development Team Universitas Trisakti.
5. Pastikan bundle identifier `id.ac.trisakti.sis.mobile` sudah terdaftar di Apple Developer.
6. Pastikan Minimum Deployments adalah iOS 15.0.
7. Pilih **Any iOS Device (arm64)**, lalu **Product > Archive**.
8. Jalankan validasi organizer sebelum distribusi ke App Store Connect.

Alternatif pemeriksaan command line:

```bash
flutter build ios --release
```

Build iOS baru dianggap terverifikasi setelah perintah atau Archive tersebut berhasil pada Mac dengan signing team yang benar.

## Catatan jaringan

Aplikasi masih mengakses chatbot melalui `http://103.28.161.71:5005`, sehingga Android masih mengizinkan cleartext traffic. Sebelum penguatan keamanan final, migrasikan chatbot ke HTTPS dengan sertifikat valid, perbarui URL aplikasi, lalu hapus izin cleartext. Untuk iOS, endpoint HTTP juga dapat membutuhkan pengecualian App Transport Security atau, lebih baik, migrasi HTTPS sebelum rilis.
