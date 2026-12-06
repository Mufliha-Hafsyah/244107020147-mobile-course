# Threat Model — Offline Notes (Week 15)

---

## 1. Ringkasan Sistem & Ruang Lingkup

**Offline Notes** (`week5_offline_notes`) adalah aplikasi Flutter offline-first untuk manajemen catatan, cache daftar post (REST API), asisten AI Chat & OCR (Google Gemini API), serta telemetri Firebase Crashlytics dan Analytics.<br>

Empat pertanyaan dasar *threat modeling*:
1. **Apa yang dilindungi?** API Key AI pengguna, isi catatan lokal, riwayat percakapan/OCR, konfigurasi aplikasi, dan integritas binary rilis.
2. **Siapa yang berpotensi menyalahgunakan?** Penyerang di jaringan publik (MitM), pihak dengan akses fisik ke perangkat hilang/di-root, serta risiko dari rantai pasok dependensi pihak ketiga.
3. **Bagaimana jalur serangannya?** Penyimpanan lokal (`SharedPreferences`, SQLite, backup Android), lalu lintas jaringan HTTP/TLS, log/pesan error UI, clipboard/tangkapan layar, dan dekompilasi APK release.
4. **Kontrol apa yang tersedia?** `EncryptedSharedPreferences` via `SecretStore`, `network_security_config.xml` + `usesCleartextTraffic="false"`, validasi HTTPS & `badCertificateCallback => false`, redaksi log, `FLAG_SECURE`, dan `--obfuscate`.

---

## 2. Inventaris Aset & Pemetaan OWASP Mobile Top 10 (2024)

| ID Aset | Aset Aplikasi | Klasifikasi Data | Ancaman Relevan & Jalur Serangan | Pemetaan OWASP (2024) | Kontrol Awal (Week 14) | Risiko Awal | Kontrol Tambahan (Week 15) |
|---|---|---|---|---|---|---|---|
| **AST-01** | Google Gemini API Key (`ai_api_key`) | Terbatas | Ekstraksi dari penyimpanan tidak terenkripsi, keyboard suggestion cache, atau bocor lewat log/error UI | M1 (Improper Credential Usage), M9 (Insecure Data Storage) | Disimpan di `FlutterSecureStorage` default | **Tinggi** | Abstraksi `SecretStore` + `AndroidOptions(encryptedSharedPreferences: true)`, nonaktifkan `autocorrect`/`enableSuggestions`, redaksi log `SecureLogger` |
| **AST-02** | Komunikasi API (Gemini AI & Posts API) | Konfidensial / Publik | Penyadapan trafik (*Man-in-the-Middle*), *downgrade* ke HTTP cleartext, atau sertifikat palsu | M5 (Insecure Communication) | URL HTTPS hardcoded di `AiService` & `PostRepositoryImpl` | **Sedang–Tinggi** | `network_security_config.xml`, `usesCleartextTraffic="false"`, `AppConfig.isHttpsUrl`, `buildSecureDio` dengan `badCertificateCallback => false` |
| **AST-03** | Basis data catatan lokal (`offline_notes.db`) & cache | Konfidensial | Ekstraksi data melalui *ADB backup* atau akses fisik perangkat | M8 (Security Misconfiguration), M9 (Insecure Data Storage) | SQLite lokal tanpa pembatasan backup di Manifest | **Sedang** | Nonaktifkan `android:allowBackup="false"`, terapkan *data minimization* pada payload telemetri |
| **AST-04** | Output Chat AI, OCR, & Pesan Error UI | Konfidensial | Kebocoran detail internal/exception mentah di UI atau tangkapan layar pada *recent apps* | M4 (Insufficient Input/Output Validation), M6 (Inadequate Privacy Controls) | Menampilkan `e.toString()` mentah di `ChatScreen` & `OcrScreen` | **Sedang** | Sanitasi pesan error di UI, `SecureLogger` aktif hanya di `kDebugMode`, dan `FLAG_SECURE` pada `MainActivity` |
| **AST-05** | Binary APK/AAB Rilis & Dependensi Pub | Internal | *Reverse engineering* kode Dart mudah dibaca dan potensi dependensi usang/rentan | M2 (Inadequate Supply Chain Security), M7 (Insufficient Binary Protections) | Build APK tanpa `--obfuscate`, release memakai debug signing | **Sedang** | Build dengan `--obfuscate --split-debug-info=build/symbols`, audit `flutter pub outdated`/`deps`, dokumentasi signing di `risk-register.md` |
| **AST-06** | Telemetri Crashlytics & Analytics | Internal | Pengiriman data pribadi (PII) atau isi catatan ke dashboard monitoring pihak ketiga | M6 (Inadequate Privacy Controls) | Hanya mencatat `logAppOpen()` dan error fatal | **Rendah** | Menjaga agar isi catatan, teks OCR, prompt chat, dan API key tidak pernah dikirim ke Analytics/Crashlytics |

---

## 3. Prioritas Penanganan
1. **Prioritas Tinggi:** Pengamanan `AST-01` (kredensial API Key & redaksi log) dan `AST-02` (penolakan cleartext & validasi TLS).
2. **Prioritas Sedang:** Pembatasan backup Android (`AST-03`), sanitasi error UI (`AST-04`), dan *obfuscation* serta audit dependensi (`AST-05`).
3. **Prioritas Rendah (Pemantauan):** Mempertahankan disiplin *data minimization* pada telemetri (`AST-06`).