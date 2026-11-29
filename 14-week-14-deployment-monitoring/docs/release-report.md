# Release Report - Week 14

## 1. Kandidat Beta
- **Versi Aplikasi:** 1.0.0
- **Build Number:** 21 (tercatat di `pubspec.yaml`)
- **Commit Terakhir:** `d229437` (dari Week 13 CI/CD)
- **AAB:** Berhasil di-build via CI/CD (artefak `android-builds.zip` sudah diunduh).
- **Hasil Pemeriksaan:** `flutter analyze` bersih, `flutter test` lulus (18 test).

## 2. Distribusi
- **Metode:** Firebase App Distribution.
- **APK:** Berhasil di-build lokal (`flutter build apk --release`) dengan ukuran 54.4 MB.
- **Testers:** `muflihahafsyah@gmail.com` (sebagai penguji internal).
- **Bukti:** 
  - CLI Output: `app-distribution-cli.png`
  - Dashboard Firebase: `app-distribution-console.png`
- **Catatan Rilis:** "Beta release Campus Notify v1.0.0+21"

## 3. Hasil Uji & Temuan
- Aplikasi berjalan normal di perangkat fisik.
- **Temuan (Disengaja untuk testing):** Aplikasi berhasil menangkap 3 *error* yang dipicu secara sengaja (1x `Future.delayed`, 1x `Crashlytics.crash()`, 1x `ProviderScope` error).
- **Dampak:** *Crash* tercatat di dashboard Crashlytics dengan detail perangkat dan *stack trace*.

## 4. Keputusan & Langkah Berikutnya
- **Keputusan:** Rilis beta **dapat dilanjutkan** karena tidak ada *crash* di alur utama (error yang muncul hanya dari pengujian).
- **Langkah Berikutnya:** 
  - Memperbaiki kode agar lebih *null-safe*.
  - Mendaftarkan akun Firebase App Distribution untuk rilis beta selanjutnya.
  - Menambahkan *event* Analytics yang lebih spesifik (misal: `note_created`).

## 5. Penggunaan AI & Log
- **Log yang Disamarkan:** Saat meminta bantuan AI (DeepSeek) untuk menganalisis *error* Gradle/Firebase, URL privat dan token API telah dihapus (diganti dengan `[REDACTED]`).
- **Verifikasi Saran AI:** Saran dari AI diverifikasi dengan menjalankan ulang perintah di terminal lokal dan membandingkan hasilnya dengan log error asli.