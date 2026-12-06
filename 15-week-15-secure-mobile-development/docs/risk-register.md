# Risk Register — Offline Notes (Week 15)

Dokumen ini mencatat status akhir risiko keamanan, risiko sisa (*residual risk*) setelah *hardening*, serta keputusan penerimaan risiko beserta justifikasinya.

---

## 1. Matriks Risiko Sisa (*Residual Risk*)

| ID Risiko | Deskripsi Risiko | Kategori OWASP | Level Awal | Kontrol yang Diterapkan | Level Sisa | Keputusan | Pemilik & Jadwal Tinjau |
|---|---|---|---|---|---|---|---|
| **RSK-01** | Kebocoran Gemini API Key di perangkat pengguna yang di-root | M1, M9 | Tinggi | `SecretStore` (`EncryptedSharedPreferences`), nonaktif keyboard suggestion, tidak ada logging token | **Rendah–Sedang** | **Diterima dengan Batasan** | Mahasiswa / sebelum rilis produksi |
| **RSK-02** | Penggunaan *signing debug* pada `buildTypes.release` lokal | M8 | Sedang | `.gitignore` diperketat (`*.jks`, `key.properties`) agar siap pakai keystore privat | **Sedang** | **Diterima (Lingkungan Tugas)** | Mahasiswa / saat rilis Play Store |
| **RSK-03** | Tidak adanya *certificate pinning* statis untuk domain pihak ketiga (`googleapis.com`, `jsonplaceholder.typicode.com`) | M5 | Sedang | `network_security_config.xml` (tolak cleartext, hanya trust system CA), wajib HTTPS, `badCertificateCallback => false` | **Rendah** | **Diterima** | Mahasiswa / tiap pergantian semester |
| **RSK-04** | Kebocoran detail internal lewat log atau pesan error UI | M4, M6 | Sedang | `SecureLogger` hanya aktif di `kDebugMode` + redaksi pola token, pesan error UI disanitasi | **Sangat Rendah** | **Dimitigasi** | Selesai di Week 15 |
| **RSK-05** | Data catatan lokal (`offline_notes.db`) terekstrak lewat backup Android atau *recent apps* | M6, M8 | Sedang | `android:allowBackup="false"`, `FLAG_SECURE` di `MainActivity` | **Rendah** | **Dimitigasi** | Selesai di Week 15 |
| **RSK-06** | *Reverse engineering* binary rilis & kerentanan dependensi pihak ketiga | M2, M7 | Sedang | Build `--obfuscate --split-debug-info=build/symbols`, audit berkala `flutter pub outdated` | **Rendah** | **Dimitigasi** | Audit per rilis / CI |

---

## 2. Justifikasi Keputusan Penerimaan Risiko

1. **RSK-01 (API Key pada perangkat klien):**<br>
   Aplikasi Offline Notes saat ini beroperasi tanpa server backend perantara khusus (*BYOK — Bring Your Own Key*). Memindahkan seluruh panggilan AI ke backend berada di luar ruang lingkup praktikum minggu ini. Risiko diterima dengan syarat API Key disimpan lewat `EncryptedSharedPreferences`, pengguna didorong memakai kunci dengan pembatasan kuota, dan opsi hapus kunci selalu tersedia.
2. **RSK-02 (Signing debug pada kode repository):**<br>
   Keystore rilis beserta password tidak boleh disimpan di repository Git. Agar project tetap dapat di-build oleh dosen/penguji tanpa membagikan keystore pribadi, konfigurasi debug signing sementara dipertahankan pada `build.gradle.kts`, sedangkan mekanisme ignore keystore sudah disiapkan di `.gitignore`.
3. **RSK-03 (Tanpa pinning statis pada domain pihak ketiga):**<br>
   Sesuai prinsip keamanan operasional, *certificate pinning* tidak diterapkan pada domain yang tidak dikendalikan sendiri (`generativelanguage.googleapis.com` dan `jsonplaceholder.typicode.com`) karena rotasi sertifikat oleh Google/Cloudflare dapat menyebabkan kegagalan koneksi massal (*denial of service* pada seluruh pengguna). Sebagai pengganti, helper `buildSecureDio` sudah mendukung `pinnedCaBytes` untuk backend milik sendiri di masa depan, sambil tetap mewajibkan TLS valid dan menolak `cleartext`.

---

## 3. Kepatuhan Privasi (UU No. 27 Tahun 2022 tentang PDP)
- **Data Minimization:** Aplikasi hanya meminta izin kamera/galeri saat fitur OCR digunakan dan tidak mengumpulkan data lokasi, kontak, atau nomor telepon.
- **Telemetri Aman:** Firebase Crashlytics dan Analytics tidak dikirimi isi catatan, teks hasil OCR, prompt percakapan, maupun API key.
- **Kontrol Pengguna:** Pengguna memiliki kontrol penuh untuk menghapus catatan lokal dan menghapus API key (`Hapus API Key`) dari halaman Pengaturan.