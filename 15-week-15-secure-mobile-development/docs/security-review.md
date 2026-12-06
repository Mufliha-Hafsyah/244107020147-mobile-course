# Security Review & AI Verification — Week 15

## 1. Metodologi Pemeriksaan

Review dilakukan mengikuti alur kerja tujuh tahap:
1. **Inventarisasi:** Memetakan aset, endpoint (`generativelanguage.googleapis.com`, `jsonplaceholder.typicode.com`), penyimpanan (`FlutterSecureStorage`, `SharedPreferences`, `sqflite`), dan konfigurasi Android.
2. **Review Statis:**
   - `flutter analyze --fatal-infos`
   - Pencarian pola sensitif pada `lib/` (`api_key`, `secret`, `password`, `token`, `http://`)
   - Audit `AndroidManifest.xml`, `build.gradle.kts`, `.gitignore`, serta `flutter pub outdated` & `flutter pub deps --style=compact`.
3. **Uji Dinamis:**
   - Inspeksi `shared_prefs` pada build debug dengan `adb shell run-as com.example.week5_offline_notes ls shared_prefs` dan `cat shared_prefs/FlutterSharedPreferences.xml`.
   - Verifikasi nilai `dark_mode` dan `last_opened_at` terbaca sebagai teks biasa (non-sensitif), sedangkan `ai_api_key` tidak muncul sebagai teks biasa di `FlutterSharedPreferences.xml`.
4. **Hardening & Uji Ulang:** Menerapkan perbaikan kode, menulis `test/security_test.dart`, dan menguji build `--obfuscate --split-debug-info=build/symbols`.

---

## 2. Daftar Temuan & Mitigasi

### `SEC-001` — `FlutterSecureStorage` tanpa opsi enkripsi Android eksplisit & tanpa abstraksi

- **Kategori OWASP:** M1 (Improper Credential Usage), M9 (Insecure Data Storage)
- **Bukti:** Di `lib/ai/ai_service.dart` (versi Week 14), `_storage = const FlutterSecureStorage()` dipanggil langsung tanpa `AndroidOptions(encryptedSharedPreferences: true)` dan tidak dapat diganti *fake* pada unit test.
- **Dampak:** Sulit memverifikasi alur penghapusan/validasi kunci secara otomatis dan tidak memastikan penggunaan `EncryptedSharedPreferences` secara eksplisit di Android.
- **Kemungkinan:** Sedang | **Severity:** Tinggi
- **Mitigasi:** Membuat interface `SecretStore` dan implementasi `SecureSecretStore` (`lib/core/secret_store.dart`) dengan `AndroidOptions(encryptedSharedPreferences: true)`, serta menonaktifkan `autocorrect`/`enableSuggestions` pada `TextField` API key di `SettingsPage`.
- **Verifikasi:** Unit test di `test/security_test.dart` (`FakeSecretStore`) membuktikan simpan, baca, validasi spasi kosong, dan hapus kunci berjalan benar.
- **Status:** **Diperbaiki**

### `SEC-002` — Tidak ada konfigurasi penolakan *cleartext traffic* dan pembatasan backup di Android

- **Kategori OWASP:** M5 (Insecure Communication), M8 (Security Misconfiguration)
- **Bukti:** `android/app/src/main/AndroidManifest.xml` (Week 14) belum mendeklarasikan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, maupun `android:networkSecurityConfig`.
- **Dampak:** Data lokal (`offline_notes.db` dan preferensi) berisiko ikut terbawa pada mekanisme backup standar Android, serta tidak ada pengaman level OS untuk memblokir lalu lintas HTTP tidak terenkripsi.
- **Kemungkinan:** Sedang | **Severity:** Tinggi
- **Mitigasi:** Menambahkan `android/app/src/main/res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"`) serta memperbarui `AndroidManifest.xml`.
- **Verifikasi:** Inspeksi XML konfigurasi dan verifikasi build APK release tetap berjalan normal.
- **Status:** **Diperbaiki**

### `SEC-003` — URL endpoint hardcoded & belum ada validasi wajib HTTPS / `badCertificateCallback`

- **Kategori OWASP:** M5 (Insecure Communication), M8 (Security Misconfiguration)
- **Bukti:** `lib/ai/ai_service.dart` dan `lib/features/posts/data/repositories/post_repository_impl.dart` menanam URL langsung dan memakai `Dio()` default tanpa wrapper `SecurityContext` maupun penolakan sertifikat buruk.
- **Dampak:** Sulit memisahkan environment staging/produksi secara aman dan tidak ada penjagaan kode jika URL non-HTTPS masuk saat konfigurasi.
- **Kemungkinan:** Sedang | **Severity:** Sedang
- **Mitigasi:** Membuat `lib/core/app_config.dart` (`String.fromEnvironment`) dengan `AppConfig.isHttpsUrl()`, serta `lib/core/network_security.dart` (`buildSecureDio` dengan `badCertificateCallback = (_, _, _) => false` dan dukungan opsional `pinnedCaBytes`).
- **Verifikasi:** Uji negatif di `test/security_test.dart` memastikan URL `http://` ditolak sebelum request dikirim.
- **Status:** **Diperbaiki**

### `SEC-004` — Kebocoran pesan exception mentah (`e.toString()`) di UI Chat & OCR

- **Kategori OWASP:** M4 (Insufficient Input/Output Validation), M6 (Inadequate Privacy Controls)
- **Bukti:** `lib/features/chat/chat_screen.dart` dan `lib/features/chat/ocr_screen.dart` sebelumnya menampilkan `'Error: ${e.toString()}'` langsung ke layar pengguna.
- **Dampak:** Detail teknis internal (URL endpoint, status HTTP, atau detail exception library) dapat terlihat oleh pengguna atau ikut tertangkap dalam screenshot.
- **Kemungkinan:** Tinggi | **Severity:** Sedang
- **Mitigasi:** Membuat `lib/core/secure_logger.dart` (`SecureLogger.logDebug` aktif hanya di `kDebugMode` dengan redaksi pola `AIza...` dan `Bearer ...`) dan mengganti tampilan error UI dengan pesan umum yang ramah pengguna.
- **Verifikasi:** Unit test `SecureLogger.redact` di `test/security_test.dart` serta review kode UI.
- **Status:** **Diperbaiki**

### `SEC-005` — Build release tanpa obfuscation dan tanpa `FLAG_SECURE`

- **Kategori OWASP:** M7 (Insufficient Binary Protections), M6 (Inadequate Privacy Controls)
- **Bukti:** Rilis Week 14 dibangun menggunakan `flutter build apk --release` tanpa `--obfuscate` dan `MainActivity.kt` belum memasang `FLAG_SECURE`.
- **Dampak:** Simbol Dart mudah dibaca saat binary dibongkar dan tampilan layar aplikasi dapat terlihat pada *recent apps switcher*.
- **Kemungkinan:** Sedang | **Severity:** Sedang
- **Mitigasi:** Menambahkan `WindowManager.LayoutParams.FLAG_SECURE` di `MainActivity.kt` dan mendokumentasikan perintah build `--obfuscate --split-debug-info=build/symbols`.
- **Verifikasi:** Build `flutter build apk --release --obfuscate --split-debug-info=build/symbols` berhasil dan menghasilkan artefak simbol terpisah di `build/symbols`.
- **Status:** **Diperbaiki**

### `SEC-006` — `build.gradle.kts` release masih memakai `signingConfigs.getByName("debug")`

- **Kategori OWASP:** M8 (Security Misconfiguration)
- **Bukti:** `android/app/build.gradle.kts` baris 40 menggunakan `signingConfig = signingConfigs.getByName("debug")` untuk `buildTypes.release`.
- **Dampak:** Build bertanda tangan debug tidak aman dan ditolak oleh Google Play Store untuk distribusi produksi.
- **Kemungkinan:** Rendah (di lingkungan praktikum) | **Severity:** Sedang
- **Mitigasi:** Memastikan file `*.jks`, `*.keystore`, dan `key.properties` masuk ke `.gitignore` agar siap memakai keystore rilis privat di luar repositori; untuk tugas praktikum lokal, risiko dicatat pada `risk-register.md`.
- **Status:** **Diterima (Sementara untuk Lingkungan Praktikum)**

---

## 3. Dokumentasi AI Challenge & Verification Checklist (Step #8)

### Konteks & Prompt yang Disamarkan

Potongan kode `AiService` dan `AndroidManifest.xml` (dengan seluruh API key, URL internal, dan identitas Firebase dihapus) diberikan ke asisten AI dengan prompt:
> *"Peran: reviewer keamanan aplikasi mobile. Konteks: aplikasi Flutter, autentikasi/API key lokal, Dio/http, penyimpanan lokal. Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024). Berikan kategori, alasan, dampak, bukti yang perlu diperiksa, dan langkah verifikasi."*

### Hasil Verifikasi Manual (Checklist)

| Poin Verifikasi | Hasil Pengecekan |
|---|---|
| Temuan merujuk kode yang benar-benar ada? | **Ya**, `AiService` sebelumnya memang memakai `http.post` dan `FlutterSecureStorage()` langsung, dan `AndroidManifest.xml` belum mengatur `allowBackup`/`usesCleartextTraffic`. |
| Ada *false positive*? | **Ya**, AI sempat menandai `PrefsRepository` (`SharedPreferences`) sebagai temuan kritis M9; setelah dicek manual, `PrefsRepository` hanya menyimpan `dark_mode` (bool) dan `last_opened_at` (timestamp), bukan kredensial/PII. |
| Ada *false negative* yang terlewat AI? | **Ya**, AI tidak menyoroti kebocoran `e.toString()` di `chat_screen.dart` dan `ocr_screen.dart`, serta `autocorrect` pada `TextField` API key di `settings_page.dart`. |
| Rekomendasi ditolak setelah verifikasi | (1) Pinning statis ke domain Google/JSONPlaceholder (berisiko putus saat rotasi sertifikat pihak ketiga). <br> (2) Menyimpan API key rahasia melalui `--dart-define` (ikut terkompilasi ke binary). |
| Perbaikan terpilih (*Refactoring Challenge*) | Refactoring `AiService` menggunakan abstraksi `SecretStore` + `AppConfig.isHttpsUrl` + `SecureLogger`, disertai unit test positif dan negatif di `test/security_test.dart`. |