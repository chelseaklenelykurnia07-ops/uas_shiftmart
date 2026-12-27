# ShiftMart — Aplikasi Jadwal Shift dan Lembur

| | |
|---|---|
| **Nama Mahasiswa** | Chelsea Klenely Kurnia Halim |
| **NIM** | 2401020085 |
| **Judul Aplikasi** | ShiftMart — Aplikasi Jadwal Shift dan Lembur |
| **Mata Kuliah** | Pemrograman Mobile (IF23P1903) — UAS |
| **Teknologi** | Flutter (Dart 3), `go_router`, `provider`, `sqflite`, `google_fonts` |

---

## Ringkasan Aplikasi

**ShiftMart** adalah aplikasi manajemen jadwal shift, pencatatan presensi harian, persetujuan tukar shift, dan perhitungan upah lembur untuk operasional minimarket. Aplikasi dirancang untuk **satu peran (atasan/admin toko)** yang bekerja secara lokal (offline-first) menggunakan basis data SQLite (`sqflite`) di perangkat mobile/desktop, serta mendukung penyimpanan `localStorage` saat dijalankan pada target Web (Chrome/Edge).

### Fitur yang Diimplementasikan
- **F1 — Data Karyawan**: Tambah, lihat, cari, ubah, dan hapus karyawan (nama wajib diisi, gaji bulanan > 0). Penghapusan meminta konfirmasi dan secara otomatis menghapus jadwal, presensi, dan pengajuan tukar shift terkait melalui `ON DELETE CASCADE`.
- **F2 — Master Shift**: Terisi otomatis saat aplikasi pertama dibuka (`Pagi 07:00–15:00`, `Siang 15:00–23:00`, `Malam 23:00–07:00`).
- **F3 — Jadwal Mingguan**: Matriks Senin–Minggu per karyawan. Setiap penambahan/perubahan jadwal divalidasi terhadap aturan istirahat minimal **8 jam (R1)** dan maksimal **6 hari kerja per minggu (R2)**. Pelanggaran ditolak dengan pesan alasan yang spesifik.
- **F4 — Presensi**: Pencatatan jam masuk & jam keluar (mendukung status *Sedang Kerja* saat `waktu_keluar` belum diisi, serta perhitungan otomatis **shift lewat tengah malam +1 hari**).
- **F5 — Rekap Lembur**: Filter periode & karyawan, menampilkan total jam lembur, total upah lembur, tarif per jam (`gaji / 173`), dan rincian harian (tarif 1,5× jam pertama dan 2× jam berikutnya, proporsional per menit, dibulatkan ke rupiah terdekat per hari).
- **B1 — Tukar Shift (Bonus)**: Pengajuan tukar shift dengan filter status (`menunggu`, `disetujui`, `ditolak`). Sebelum disetujui, sistem memeriksa ulang aturan jadwal untuk **kedua karyawan**, lalu menukar `karyawan_id` kedua jadwal secara atomik dalam satu transaksi SQLite.

---

## Screenshot Aplikasi

### 1. Beranda
Menampilkan sapaan admin, shift yang sedang berjalan, ringkasan toko, menu utama, serta jadwal hari ini.

![Beranda ShiftMart](screenshots/Screenshot%202026-12-27%20213627.png)

### 2. Jadwal Mingguan
Matriks jadwal Senin–Minggu per karyawan lengkap dengan navigasi minggu, legenda shift, dan validasi aturan R1 & R2.

![Jadwal Mingguan ShiftMart](screenshots/Screenshot%202026-12-27%20213640.png)

### 3. Catat Presensi
Formulir pencatatan jam masuk & jam keluar dengan kalkulasi otomatis durasi kerja, lembur, dan dukungan shift lewat tengah malam.

![Catat Presensi ShiftMart](screenshots/Screenshot%202026-12-27%20213703.png)

### 4. Rekap Lembur
Filter periode dan karyawan untuk melihat total upah lembur, total jam lembur, serta rincian perhitungan tarif 1,5× dan 2× per hari.

![Rekap Lembur ShiftMart](screenshots/Screenshot%202026-12-27%20213718.png)

---

## Struktur Proyek

```text
shiftmart/
├── lib/
│   ├── constants/
│   │   ├── app_theme.dart            # Palet warna, tipografi, dan tema ShiftMart
│   │   └── business_rules.dart       # Seluruh konstanta aturan bisnis (siap ubah saat demo)
│   ├── models/                       # 5 entitas ERD dengan fromMap() dan toMap()
│   │   ├── karyawan.dart
│   │   ├── shift.dart
│   │   ├── jadwal.dart
│   │   ├── presensi.dart
│   │   └── tukar_shift.dart
│   ├── services/
│   │   ├── database_service.dart     # Conditional export (SQLite IO / Web localStorage)
│   │   ├── database_service_io.dart  # SQLite (sqflite) + PRAGMA foreign_keys = ON
│   │   ├── database_service_web.dart # Adapter localStorage untuk target Web (Chrome/Edge)
│   │   ├── jadwal_validator.dart     # Pure Dart: validasi R1, R2, dan Tukar Shift
│   │   └── lembur_calculator.dart    # Pure Dart: hitung durasi, lembur, & upah (R3–R5)
│   ├── providers/
│   │   └── shiftmart_provider.dart   # State management berbasis ChangeNotifier (Provider)
│   ├── screens/                      # 7 layar utama (dengan state loading, kosong, & error)
│   │   ├── beranda_screen.dart
│   │   ├── daftar_karyawan_screen.dart
│   │   ├── form_karyawan_screen.dart
│   │   ├── jadwal_mingguan_screen.dart
│   │   ├── presensi_screen.dart
│   │   ├── rekap_lembur_screen.dart
│   │   └── tukar_shift_screen.dart
│   ├── widgets/
│   │   ├── app_shell.dart            # Bottom Navigation Bar 4 tab
│   │   ├── shift_badge.dart          # Lencana status semantik & gaya visual shift
│   │   └── state_views.dart          # Komponen Loading, Empty, dan Error
│   ├── utils/
│   │   └── formatters.dart           # Format Rupiah, tanggal Indonesia, & jam 24-jam
│   ├── router.dart                   # Konfigurasi navigasi go_router
│   └── main.dart
├── screenshots/                      # 4 tangkapan layar aplikasi untuk dokumentasi
└── test/
    ├── lembur_calculator_test.dart   # Unit test T1, T2, T6, T7, dan asumsi lembur
    ├── jadwal_validator_test.dart    # Unit test T3, T4, T5, dan validasi Tukar Shift
    ├── database_service_test.dart    # Uji model fromMap/toMap, auto-seed, CASCADE, transaksi swap
    └── widget_test.dart              # Uji render awal & navigasi aplikasi
```

---

## Cara Menjalankan

1. Pastikan Flutter SDK stable terbaru sudah terpasang (`flutter doctor`).
2. Clone repository dan pasang dependensi:
   ```bash
   git clone https://github.com/chelseaklenelykurnia07-ops/uas_shiftmart.git
   cd uas_shiftmart
   flutter pub get
   ```
3. Jalankan aplikasi:
   - **Android (emulator / perangkat fisik):**
     ```bash
     flutter run
     ```
   - **Browser Web (Chrome / Edge):**
     ```bash
     flutter run -d chrome
     ```
   - **Windows Desktop:**
     *(Pastikan Developer Mode Windows aktif lewat `start ms-settings:developers` dan Visual Studio C++ terpasang)*
     ```bash
     flutter run -d windows
     ```
4. Jalankan analisis statis dan unit test:
   ```bash
   flutter analyze
   flutter test
   ```
5. Bangun APK release untuk pengumpulan:
   ```bash
   flutter build apk --release
   ```

---

## Persiapan Demo & Perubahan Aturan Langsung

Seluruh parameter aturan bisnis berada di **satu berkas** yaitu `lib/constants/business_rules.dart`:

| Konstanta | Nilai Awal | Keterangan |
|---|---:|---|
| `minRestHours` | `8` | Jarak istirahat antar shift minimal (jam) |
| `maxWorkDaysPerWeek` | `6` | Batas hari kerja maksimal per minggu (Senin–Minggu) |
| `normalWorkHoursPerDay` | `8` | Batas jam kerja normal per hari |
| `hourlyWageDivisor` | `173` | Pembagi gaji bulanan menjadi upah per jam |
| `firstOvertimeHourMultiplier` | `1.5` | Pengali lembur jam pertama |
| `subsequentOvertimeHourMultiplier` | `2.0` | Pengali lembur jam kedua dan seterusnya |

Karena jam lembur dan upah lembur **tidak disimpan** di SQLite (dihitung dinamis dari tabel `presensi`), setiap perubahan angka di `business_rules.dart` akan langsung terlihat di layar **Rekap Lembur** dan **Presensi** setelah *hot restart*.
