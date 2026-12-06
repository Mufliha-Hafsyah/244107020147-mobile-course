# LAPORAN PRAKTIKUM - WEEK 15 PEMROGRAMAN MOBILE

## Identitas Mahasiswa

| Keterangan | Detail |
|---|---|
| Nama | Mufliha Hafsyah Shahieza |
| NIM | 244107020147 |
| Kelas | TI-3G |

---

## JOBSHEET WEEK 15: Secure Mobile Development

## Deskripsi & Ruang Lingkup

Project ini melanjutkan aplikasi **Campus Notify** (`week5_offline_notes`) dari Week 14 (Deployment & Monitoring) dengan fokus pada **keamanan sistem secara menyeluruh**, mencakup:
1. Pemodelan ancaman (*threat modeling*) berbasis **OWASP Mobile Top 10 (2024)**.
2. Audit statis dan dinamis terhadap kode sumber, penyimpanan lokal, konfigurasi Android, dan dependensi.
3. *Hardening* kode nyata: abstraksi `SecretStore` dengan `EncryptedSharedPreferences`, pemisahan konfigurasi via `--dart-define`, redaksi log/error di UI, `network_security_config.xml`, serta *obfuscation* build release.
4. Pengujian keamanan otomatis (unit test positif & negatif) dan dokumentasi *risk register*.

---

## Struktur Dokumentasi

| Berkas | Isi |
|---|---|
| [`docs/threat-model.md`](docs/threat-model.md) | Inventaris 5+ aset aplikasi, jalur serangan, pemetaan OWASP Mobile Top 10, dan risiko awal |
| [`docs/security-review.md`](docs/security-review.md) | Hasil audit statis & dinamis, temuan `SEC-001`–`SEC-006`, bukti perbaikan, dan AI Verification Checklist |
| [`docs/risk-register.md`](docs/risk-register.md) | Daftar risiko sisa (*residual risk*), keputusan mitigasi/penerimaan risiko, dan justifikasinya |

---

## Ringkasan Perbaikan (*Hardening*) yang Dilakukan

1. **Penyimpanan Kredensial & Testability (`lib/core/secret_store.dart`, `lib/ai/ai_service.dart`):** Membungkus `FlutterSecureStorage` ke dalam interface `SecretStore` dengan `AndroidOptions(encryptedSharedPreferences: true)` serta menonaktifkan `autocorrect`/`enableSuggestions` pada input API Key di `SettingsPage`.
2. **Konfigurasi Environment & HTTPS Enforcement (`lib/core/app_config.dart`, `lib/core/network_security.dart`, `post_repository_impl.dart`):** Memisahkan URL endpoint ke `--dart-define` dengan validasi wajib HTTPS serta menyediakan helper `buildSecureDio` dengan `SecurityContext` dan `badCertificateCallback => false`.
3. **Konfigurasi Platform Android (`android/.../AndroidManifest.xml`, `res/xml/network_security_config.xml`, `MainActivity.kt`):** Menonaktifkan `android:allowBackup`, menolak *cleartext traffic* (`android:usesCleartextTraffic="false"`), dan menambahkan `FLAG_SECURE`.
4. **Redaksi Log & Error Aman (`lib/core/secure_logger.dart`, `chat_screen.dart`, `ocr_screen.dart`):** Mengganti tampilan `e.toString()` mentah di UI dengan pesan ramah pengguna dan menyamarkan pola `AIza...` / `Bearer ...` pada log debug.
5. **Hardening Build Release & Security Testing (`test/security_test.dart`):** Menambahkan 7 skenario pengujian keamanan (positif & negatif) dan memverifikasi build `--obfuscate --split-debug-info=build/symbols`.

---

## Bukti Pemeriksaan & Pengujian

### 1. Uji Dinamis Penyimpanan (`SharedPreferences` vs `FlutterSecureStorage`)

Terlihat `flutter.dark_mode` tersimpan sebagai teks biasa di `FlutterSharedPreferences.xml`, sedangkan `ai_api_key` uji tersimpan terenkripsi di `FlutterSecureStorage.xml`.<br>
![Audit SharedPreferences vs SecureStorage](screenshots/shared-prefs-audit.png)

### 2. Hasil Static Analysis & Security Test
![Analyze and Test](screenshots/analyze-and-test.png)

### 3. Hasil Obfuscated Release Build
![Obfuscate Build](screenshots/obfuscate-build.png)

### 4. Audit Dependensi (`flutter pub outdated` / `deps`)
![Pub Audit](screenshots/pub-audit.png)

---

## Refleksi

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**<br>
   Kebocoran **Google Gemini API Key** pengguna (OWASP M1/M9) dan konfigurasi **cleartext/backup** pada Android (OWASP M5/M8). Jika API Key bocor melalui perangkat yang di-root, backup tidak terenkripsi, atau log error yang dikirim ke pihak luar, penyerang dapat menyalahgunakan kuota API dan membebankan biaya pada pemilik kunci.<br>

2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**<br>
   Sebelumnya, aplikasi belum memiliki `network_security_config.xml`, `allowBackup="false"`, pemisahan konfigurasi `--dart-define`, redaksi pesan error di `ChatScreen`/`OcrScreen`, serta abstraksi `SecretStore` untuk pengujian. Prioritas dilakukan berdasarkan dampak dan kemudahan implementasi: (1) mengamankan penyimpanan & mencegah kebocoran log/error, (2) mengunci transport TLS dan konfigurasi Android Manifest, lalu (3) membangun test keamanan dan obfuscation build.<br>

3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**<br>
   Saran AI untuk langsung melakukan *certificate pinning* statis terhadap domain pihak ketiga (`generativelanguage.googleapis.com` dan `jsonplaceholder.typicode.com`) serta saran memasukkan API Key lewat `--dart-define` ditolak. Alasannya: (a) sertifikat pihak ketiga dapat dirotasi sewaktu-waktu tanpa kendali kita sehingga aplikasi berisiko putus total bagi seluruh pengguna, dan (b) nilai `--dart-define` ikut terkompilasi ke binary sehingga tetap bisa diekstrak jika dipakai untuk secret.

4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**<br>
   (a) **Build lokal masih memakai signing debug** pada repository tugas karena keystore produksi tidak boleh disimpan di repository publik; untuk rilis nyata wajib memakai keystore privat / Play App Signing. (b) **Tidak mem-pin sertifikat domain pihak ketiga** dengan mitigasi memakai TLS standar + `network_security_config.xml` + `badCertificateCallback => false`. (c) **Kunci API Gemini masih disimpan di sisi klien** karena aplikasi belum memiliki backend perantara khusus; mitigasi dilakukan lewat `EncryptedSharedPreferences` dan kewajiban pengguna memakai kunci berkuota/berizin terbatas.