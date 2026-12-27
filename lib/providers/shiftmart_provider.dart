import 'package:flutter/foundation.dart';

import '../models/jadwal.dart';
import '../models/karyawan.dart';
import '../models/presensi.dart';
import '../models/shift.dart';
import '../models/tukar_shift.dart';
import '../services/database_service.dart';
import '../services/jadwal_validator.dart';
import '../services/lembur_calculator.dart';
import '../utils/formatters.dart';

/// Rincian presensi harian yang sudah digabung dengan karyawan, shift, dan hasil lembur.
class PresensiDetail {
  final Presensi presensi;
  final Jadwal jadwal;
  final Karyawan karyawan;
  final Shift shift;
  final HasilLembur? hasilLembur;

  const PresensiDetail({
    required this.presensi,
    required this.jadwal,
    required this.karyawan,
    required this.shift,
    this.hasilLembur,
  });
}

/// Rincian pengajuan tukar shift lengkap dengan kedua jadwal dan status validasi ulang.
class TukarShiftDetail {
  final TukarShift tukarShift;
  final JadwalDenganShift jadwalAsal;
  final JadwalDenganShift jadwalTujuan;
  final ValidationResult validasiTerbaru;

  const TukarShiftDetail({
    required this.tukarShift,
    required this.jadwalAsal,
    required this.jadwalTujuan,
    required this.validasiTerbaru,
  });
}

/// State management utama aplikasi ShiftMart menggunakan `ChangeNotifier` (Provider).
///
/// Menjadi penghubung antara UI, `DatabaseService` (SQLite), `JadwalValidator`,
/// dan `LemburCalculator`.
class ShiftMartProvider extends ChangeNotifier {
  final DatabaseService _db;
  final JadwalValidator validator;
  final LemburCalculator calculator;

  ShiftMartProvider({
    DatabaseService? databaseService,
    this.validator = const JadwalValidator(),
    this.calculator = const LemburCalculator(),
  }) : _db = databaseService ?? DatabaseService();

  bool _isLoading = false;
  String? _errorMessage;

  List<Karyawan> _karyawanList = [];
  List<Shift> _shiftList = [];
  List<Jadwal> _jadwalList = [];
  List<Presensi> _presensiList = [];
  List<TukarShift> _tukarShiftList = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Karyawan> get karyawanList => List.unmodifiable(_karyawanList);
  List<Shift> get shiftList => List.unmodifiable(_shiftList);
  List<Jadwal> get jadwalList => List.unmodifiable(_jadwalList);
  List<Presensi> get presensiList => List.unmodifiable(_presensiList);
  List<TukarShift> get tukarShiftList => List.unmodifiable(_tukarShiftList);

  Map<int, Karyawan> get _karyawanById => {
        for (final k in _karyawanList)
          if (k.id != null) k.id!: k,
      };

  Map<int, Shift> get _shiftById => {
        for (final s in _shiftList) s.id: s,
      };

  Map<int, Jadwal> get _jadwalById => {
        for (final j in _jadwalList)
          if (j.id != null) j.id!: j,
      };

  Map<int, Presensi> get _presensiByJadwalId => {
        for (final p in _presensiList) p.jadwalId: p,
      };

  /// Memuat seluruh data dari SQLite secara serentak.
  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _db.getAllKaryawan(),
        _db.getAllShift(),
        _db.getAllJadwal(),
        _db.getAllPresensi(),
        _db.getAllTukarShift(),
      ]);

      _karyawanList = results[0] as List<Karyawan>;
      _shiftList = results[1] as List<Shift>;
      _jadwalList = results[2] as List<Jadwal>;
      _presensiList = results[3] as List<Presensi>;
      _tukarShiftList = results[4] as List<TukarShift>;
    } catch (e) {
      _errorMessage = 'Gagal memuat data dari basis data lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengisi data contoh agar pengguna dapat langsung mencoba seluruh fitur.
  Future<void> muatDataContoh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _db.seedDemoData();
      await loadAll();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Gagal memuat data contoh: $e';
      notifyListeners();
    }
  }

  // ===================== HELPER QUERIES =====================

  Karyawan? findKaryawanById(int id) => _karyawanById[id];
  Shift? findShiftById(int id) => _shiftById[id];
  Presensi? findPresensiByJadwalId(int jadwalId) => _presensiByJadwalId[jadwalId];

  List<JadwalDenganShift> jadwalDenganShiftUntukKaryawan(int karyawanId) {
    final shiftMap = _shiftById;
    final karyawan = _karyawanById[karyawanId];
    final result = <JadwalDenganShift>[];
    for (final j in _jadwalList) {
      if (j.karyawanId != karyawanId) continue;
      final shift = shiftMap[j.shiftId];
      if (shift == null) continue;
      result.add(JadwalDenganShift(jadwal: j, shift: shift, karyawan: karyawan));
    }
    return result;
  }

  List<JadwalDenganShift> jadwalPadaTanggal(DateTime date) {
    final key = Formatters.formatDateKey(date);
    final shiftMap = _shiftById;
    final karyawanMap = _karyawanById;
    final result = <JadwalDenganShift>[];
    for (final j in _jadwalList) {
      if (j.tanggal != key) continue;
      final shift = shiftMap[j.shiftId];
      final karyawan = karyawanMap[j.karyawanId];
      if (shift == null || karyawan == null) continue;
      result.add(JadwalDenganShift(jadwal: j, shift: shift, karyawan: karyawan));
    }
    return result;
  }

  JadwalDenganShift? findJadwalKaryawanPadaTanggal(int karyawanId, DateTime date) {
    final key = Formatters.formatDateKey(date);
    final shiftMap = _shiftById;
    final karyawan = _karyawanById[karyawanId];
    for (final j in _jadwalList) {
      if (j.karyawanId == karyawanId && j.tanggal == key) {
        final shift = shiftMap[j.shiftId];
        if (shift != null) {
          return JadwalDenganShift(jadwal: j, shift: shift, karyawan: karyawan);
        }
      }
    }
    return null;
  }

  /// Jumlah hari kerja seorang karyawan pada minggu yang dimulai [monday].
  int jumlahHariKerjaMinggu(int karyawanId, DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    final dates = <String>{};
    for (final j in _jadwalList) {
      if (j.karyawanId != karyawanId) continue;
      final d = j.tanggalDate;
      if (!d.isBefore(monday) && !d.isAfter(sunday)) {
        dates.add(j.tanggal);
      }
    }
    return dates.length;
  }

  /// Daftar presensi detail untuk tanggal tertentu (atau semua jika [date] null).
  List<PresensiDetail> daftarPresensiDetail({
    DateTime? date,
    DateTime? startDate,
    DateTime? endDate,
    int? karyawanId,
  }) {
    final jadwalMap = _jadwalById;
    final karyawanMap = _karyawanById;
    final shiftMap = _shiftById;
    final dateKey = date != null ? Formatters.formatDateKey(date) : null;

    final items = <PresensiDetail>[];
    for (final p in _presensiList) {
      final jadwal = jadwalMap[p.jadwalId];
      if (jadwal == null) continue;
      final karyawan = karyawanMap[jadwal.karyawanId];
      final shift = shiftMap[jadwal.shiftId];
      if (karyawan == null || shift == null) continue;

      if (karyawanId != null && karyawan.id != karyawanId) continue;
      if (dateKey != null && jadwal.tanggal != dateKey) continue;
      if (startDate != null && jadwal.tanggalDate.isBefore(startDate)) continue;
      if (endDate != null && jadwal.tanggalDate.isAfter(endDate)) continue;

      HasilLembur? hasil;
      if (p.waktuKeluar != null && p.waktuKeluar!.isAfter(p.waktuMasuk)) {
        hasil = calculator.hitungLembur(
          waktuMasuk: p.waktuMasuk,
          waktuKeluar: p.waktuKeluar!,
          gajiBulanan: p.gajiSaatItu,
        );
      }

      items.add(
        PresensiDetail(
          presensi: p,
          jadwal: jadwal,
          karyawan: karyawan,
          shift: shift,
          hasilLembur: hasil,
        ),
      );
    }

    items.sort((a, b) => b.jadwal.tanggal.compareTo(a.jadwal.tanggal));
    return items;
  }

  /// Daftar pengajuan tukar shift lengkap dengan hasil validasi aturan terkini.
  List<TukarShiftDetail> daftarTukarShiftDetail({StatusTukarShift? filterStatus}) {
    final jadwalMap = _jadwalById;
    final karyawanMap = _karyawanById;
    final shiftMap = _shiftById;

    final result = <TukarShiftDetail>[];
    for (final ts in _tukarShiftList) {
      if (filterStatus != null && ts.status != filterStatus) continue;
      final jAsal = jadwalMap[ts.jadwalAsalId];
      final jTujuan = jadwalMap[ts.jadwalTujuanId];
      if (jAsal == null || jTujuan == null) continue;

      final kAsal = karyawanMap[jAsal.karyawanId];
      final kTujuan = karyawanMap[jTujuan.karyawanId];
      final sAsal = shiftMap[jAsal.shiftId];
      final sTujuan = shiftMap[jTujuan.shiftId];
      if (kAsal == null || kTujuan == null || sAsal == null || sTujuan == null) {
        continue;
      }

      final detailAsal = JadwalDenganShift(jadwal: jAsal, shift: sAsal, karyawan: kAsal);
      final detailTujuan = JadwalDenganShift(jadwal: jTujuan, shift: sTujuan, karyawan: kTujuan);

      final validasi = ts.status == StatusTukarShift.menunggu
          ? validator.validateTukarShift(
              jadwalAsal: detailAsal,
              jadwalTujuan: detailTujuan,
              semuaJadwalKaryawanAsal: jadwalDenganShiftUntukKaryawan(jAsal.karyawanId),
              semuaJadwalKaryawanTujuan: jadwalDenganShiftUntukKaryawan(jTujuan.karyawanId),
              namaKaryawanAsal: kAsal.nama,
              namaKaryawanTujuan: kTujuan.nama,
            )
          : const ValidationResult.ok();

      result.add(
        TukarShiftDetail(
          tukarShift: ts,
          jadwalAsal: detailAsal,
          jadwalTujuan: detailTujuan,
          validasiTerbaru: validasi,
        ),
      );
    }
    return result;
  }

  int get jumlahTukarShiftMenunggu => _tukarShiftList
      .where((ts) => ts.status == StatusTukarShift.menunggu)
      .length;

  /// Menghitung total jam lembur untuk rentang tanggal tertentu.
  double totalJamLemburPeriode(DateTime start, DateTime end, {int? karyawanId}) {
    final details = daftarPresensiDetail(
      startDate: start,
      endDate: end,
      karyawanId: karyawanId,
    );
    return details.fold<double>(
      0.0,
      (sum, item) => sum + (item.hasilLembur?.jamLembur ?? 0.0),
    );
  }

  // ===================== MUTASI KARYAWAN (F1) =====================

  Future<String?> tambahKaryawan({
    required String nama,
    required int gajiBulanan,
  }) async {
    final trimmed = nama.trim();
    if (trimmed.isEmpty) return 'Nama karyawan wajib diisi.';
    if (gajiBulanan <= 0) return 'Gaji bulanan harus lebih dari Rp0.';

    try {
      await _db.insertKaryawan(
        Karyawan(
          nama: trimmed,
          gajiBulanan: gajiBulanan,
          createdAt: DateTime.now(),
        ),
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menyimpan karyawan: $e';
    }
  }

  Future<String?> ubahKaryawan({
    required int id,
    required String nama,
    required int gajiBulanan,
  }) async {
    final trimmed = nama.trim();
    if (trimmed.isEmpty) return 'Nama karyawan wajib diisi.';
    if (gajiBulanan <= 0) return 'Gaji bulanan harus lebih dari Rp0.';

    final existing = _karyawanById[id];
    if (existing == null) return 'Data karyawan tidak ditemukan.';

    try {
      await _db.updateKaryawan(
        existing.copyWith(nama: trimmed, gajiBulanan: gajiBulanan),
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal mengubah data karyawan: $e';
    }
  }

  Future<String?> hapusKaryawan(int id) async {
    try {
      await _db.deleteKaryawan(id);
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menghapus karyawan: $e';
    }
  }

  // ===================== MUTASI JADWAL (F3) =====================

  /// Menyimpan jadwal baru atau memperbarui shift pada tanggal tersebut setelah
  /// melewati seluruh validasi R1 (istirahat >= 8 jam) dan R2 (maks 6 hari/minggu).
  Future<ValidationResult> simpanJadwal({
    required int karyawanId,
    required int shiftId,
    required DateTime tanggal,
    int? existingJadwalId,
  }) async {
    final karyawan = _karyawanById[karyawanId];
    final shift = _shiftById[shiftId];
    if (karyawan == null || shift == null) {
      return const ValidationResult.gagal(
        judul: 'Data Tidak Lengkap',
        alasan: 'Karyawan atau shift yang dipilih tidak ditemukan.',
      );
    }

    final tanggalKey = Formatters.formatDateKey(tanggal);
    final kandidat = JadwalDenganShift(
      jadwal: Jadwal(
        id: existingJadwalId,
        karyawanId: karyawanId,
        shiftId: shiftId,
        tanggal: tanggalKey,
      ),
      shift: shift,
      karyawan: karyawan,
    );

    final validasi = validator.validateJadwal(
      kandidat: kandidat,
      jadwalEksistingKaryawan: jadwalDenganShiftUntukKaryawan(karyawanId),
      ignoreJadwalId: existingJadwalId,
      namaKaryawan: karyawan.nama,
    );

    if (!validasi.valid) {
      return validasi;
    }

    try {
      if (existingJadwalId == null) {
        await _db.insertJadwal(kandidat.jadwal);
      } else {
        await _db.updateJadwal(kandidat.jadwal);
      }
      await loadAll();
      return const ValidationResult.ok();
    } catch (e) {
      return ValidationResult.gagal(
        judul: 'Gagal Menyimpan Jadwal',
        alasan: 'Terjadi kesalahan saat menyimpan ke basis data: $e',
      );
    }
  }

  Future<String?> hapusJadwal(int jadwalId) async {
    try {
      await _db.deleteJadwal(jadwalId);
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menghapus jadwal: $e';
    }
  }

  // ===================== MUTASI PRESENSI (F4) =====================

  Future<String?> simpanPresensi({
    required int jadwalId,
    required DateTime waktuMasuk,
    DateTime? waktuKeluar,
  }) async {
    final jadwal = _jadwalById[jadwalId];
    if (jadwal == null) return 'Jadwal tidak ditemukan.';

    final karyawan = _karyawanById[jadwal.karyawanId];
    if (karyawan == null) return 'Karyawan tidak ditemukan.';

    if (waktuKeluar != null && !waktuKeluar.isAfter(waktuMasuk)) {
      return 'Jam keluar harus setelah jam masuk.';
    }

    try {
      await _db.upsertPresensi(
        Presensi(
          jadwalId: jadwalId,
          waktuMasuk: waktuMasuk,
          waktuKeluar: waktuKeluar,
          gajiSaatItu: karyawan.gajiBulanan,
        ),
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menyimpan presensi: $e';
    }
  }

  Future<String?> hapusPresensi(int presensiId) async {
    try {
      await _db.deletePresensi(presensiId);
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menghapus presensi: $e';
    }
  }

  // ===================== MUTASI TUKAR SHIFT (BONUS B1) =====================

  Future<String?> ajukanTukarShift({
    required int jadwalAsalId,
    required int jadwalTujuanId,
  }) async {
    final jAsal = _jadwalById[jadwalAsalId];
    final jTujuan = _jadwalById[jadwalTujuanId];
    if (jAsal == null || jTujuan == null) {
      return 'Jadwal asal atau tujuan tidak ditemukan.';
    }
    if (jAsal.id == jTujuan.id) {
      return 'Pilih dua jadwal yang berbeda untuk ditukar.';
    }
    if (jAsal.karyawanId == jTujuan.karyawanId) {
      return 'Tukar shift harus antara dua karyawan berbeda.';
    }

    try {
      await _db.insertTukarShift(
        TukarShift(
          jadwalAsalId: jadwalAsalId,
          jadwalTujuanId: jadwalTujuanId,
          status: StatusTukarShift.menunggu,
          diajukanAt: DateTime.now(),
        ),
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal membuat pengajuan tukar shift: $e';
    }
  }

  /// Menyetujui pengajuan tukar shift setelah memeriksa ulang aturan jadwal
  /// untuk kedua karyawan (PRD B1).
  Future<ValidationResult> setujuiTukarShift(int tukarShiftId) async {
    final detailList = daftarTukarShiftDetail();
    final matches = detailList.where((d) => d.tukarShift.id == tukarShiftId);
    if (matches.isEmpty) {
      return const ValidationResult.gagal(
        judul: 'Pengajuan Tidak Ditemukan',
        alasan: 'Data pengajuan tukar shift tidak lagi tersedia.',
      );
    }

    final detail = matches.first;
    if (detail.tukarShift.status != StatusTukarShift.menunggu) {
      return const ValidationResult.gagal(
        judul: 'Sudah Diputuskan',
        alasan: 'Pengajuan tukar shift ini sudah diproses sebelumnya.',
      );
    }

    // Periksa ulang aturan jadwal untuk kedua karyawan sebelum menyetujui.
    final validasi = validator.validateTukarShift(
      jadwalAsal: detail.jadwalAsal,
      jadwalTujuan: detail.jadwalTujuan,
      semuaJadwalKaryawanAsal:
          jadwalDenganShiftUntukKaryawan(detail.jadwalAsal.jadwal.karyawanId),
      semuaJadwalKaryawanTujuan:
          jadwalDenganShiftUntukKaryawan(detail.jadwalTujuan.jadwal.karyawanId),
      namaKaryawanAsal: detail.jadwalAsal.karyawan?.nama,
      namaKaryawanTujuan: detail.jadwalTujuan.karyawan?.nama,
    );

    if (!validasi.valid) {
      return validasi;
    }

    try {
      await _db.approveTukarShift(
        tukarShiftId: tukarShiftId,
        jadwalAsal: detail.jadwalAsal.jadwal,
        jadwalTujuan: detail.jadwalTujuan.jadwal,
      );
      await loadAll();
      return const ValidationResult.ok();
    } catch (e) {
      return ValidationResult.gagal(
        judul: 'Gagal Menyetujui Tukar Shift',
        alasan: 'Terjadi kesalahan transaksi basis data: $e',
      );
    }
  }

  Future<String?> tolakTukarShift(int tukarShiftId) async {
    try {
      await _db.rejectTukarShift(tukarShiftId);
      await loadAll();
      return null;
    } catch (e) {
      return 'Gagal menolak pengajuan: $e';
    }
  }
}
