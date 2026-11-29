# LAPORAN PRAKTIKUM - WEEK 14 PEMROGRAMAN MOBILE

## Identitas Mahasiswa

| Keterangan | Detail |
|---|---|
| Nama | Mufliha Hafsyah Shahieza |
| NIM | 244107020147 |
| Kelas | TI-3G |

---

## JOBSHEET WEEK 14 Deployment dan Monitoring

---

## Deskripsi Project
Project ini adalah kelanjutan dari Week 13 (CI/CD & Automation). Pada Week 14, fokus pekerjaan adalah **Deployment dan Monitoring**. Aplikasi Flutter (Notes/To-Do) diintegrasikan dengan **Firebase Crashlytics** untuk memantau *crash* (error fatal) dan **Firebase Analytics** untuk memantau aktivitas pengguna secara *real-time*.<br><br>

**Stack:** Flutter, Riverpod, Firebase Core, Firebase Crashlytics, Firebase Analytics.

---

### Konfigurasi Firebase & Telemetry

Aplikasi dihubungkan ke project Firebase `campus-notify-mufliha` menggunakan FlutterFire CLI.<br> 

**Implementasi di `main.dart`:**
1. **Inisialisasi:** `Firebase.initializeApp()` dipanggil sebelum aplikasi berjalan.
2. **Crashlytics:** Menggunakan `FlutterError.onError` dan `PlatformDispatcher.instance.onError` untuk menangkap semua jenis error (UI maupun platform) dan mengirimkannya ke dashboard Crashlytics.
3. **Analytics:** Menggunakan `FirebaseAnalytics.instance.logAppOpen()` untuk mencatat setiap kali aplikasi dibuka.<br>

**Kode `main.dart`:**<br>
![Setup Code](screenshots/setup-code-evidence.png)

---

### Bukti Hasil Monitoring (Crashlytics)

Dilakukan pengujian dengan memicu *error* buatan untuk memastikan Crashlytics bekerja. Hasilnya, dashboard Crashlytics berhasil menangkap 3 *error* berbeda (termasuk error buatan dan error UI `ProviderScope` yang sempat terjadi saat pengembangan).<br>

**Bukti UI Crashlytics:**<br>
![Crashlytics Graph](screenshots/crashlytics-graph.png)<br>
![Crashlytics Issues](screenshots/crashlytics-issues.png)

---

### Bukti Hasil Monitoring (Analytics)

Halaman *Realtime Analytics* dan *Dashboard* berhasil diakses setelah fitur Google Analytics diaktifkan pada project Firebase. Meskipun data *user* mungkin membutuhkan waktu (delay) untuk muncul di dashboard, konfigurasi event sudah berjalan dengan baik.<br>

**Bukti UI Analytics:**<br>
![Analytics Dashboard](screenshots/analytics-evidence.png)

---

### Distribusi & Laporan Rilis
Distribusi beta dilakukan menggunakan **Firebase App Distribution** ke email `muflihahafsyah@gmail.com` sebagai penguji internal. Aplikasi berhasil di-build dan di-upload dengan status *Invited* di dashboard Firebase. Laporan lengkap mengenai distribusi, hasil uji, dan keputusan rilis dapat dilihat di [`docs/release-report.md`](docs/release-report.md).<br>

**Bukti Distribusi (CLI & Dashboard):**<br>
![App Distribution CLI](screenshots/app-distribution-cli.png)<br>
![App Distribution Console](screenshots/app-distribution-console.png)

---

### Refleksi

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**<br>
Jawaban:<br>
Bukti yang diperlukan adalah **laporan Crash-free users/sessions** yang tinggi (di atas 99%). Jika di dashboard Crashlytics masih ada *crash* fatal di alur utama (misal saat buka aplikasi atau tambah catatan), distribusi harus ditahan. Selain itu, *feedback* dari *tester* internal juga menjadi bukti kualitatif yang penting.

2. **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**<br>
Jawaban:<br>
Keputusan diambil berdasarkan data agregat. Jika *crash rate* rendah dan hanya terjadi pada perangkat tertentu (bukan alur utama), rilis bisa dilanjutkan sambil menyiapkan *hotfix*. Namun, jika *crash* terjadi pada fitur inti (seperti gagal simpan catatan) dan berdampak pada banyak pengguna, rilis harus **ditahan** dan *rollback* ke versi sebelumnya.

3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**<br>
Jawaban:<br>
Data yang tidak boleh dikirim adalah **data pribadi yang sensitif (PII)**, seperti: password, token akses, email asli, nomor telepon, isi catatan pengguna, dan koordinat lokasi presisi. Firebase Crashlytics dan Analytics sebaiknya hanya menerima data teknis (stack trace, versi aplikasi, tipe perangkat) dan data agregat non-sensitif (nama event, layar yang dibuka).