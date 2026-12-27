import 'dart:convert';
import 'dart:js_interop';

import '../models/jadwal.dart';
import '../models/karyawan.dart';
import '../models/presensi.dart';
import '../models/shift.dart';
import '../models/tukar_shift.dart';
import '../utils/formatters.dart';

@JS('window.localStorage')
external _WebStorage get _localStorage;

extension type _WebStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

/// Implementasi DatabaseService khusus Web (Chrome/Edge) menggunakan localStorage.
/// Menyediakan perilaku identik dengan SQLite (auto-seed 3 shift, CASCADE delete,
/// gaji_saat_itu tetap terjaga, dan pertukaran karyawan_id pada tukar shift).
class DatabaseService {
  static const String _storageKey = 'shiftmart_web_db_v1';

  DatabaseService({
    Object? databaseFactoryOverride,
    String? databasePathOverride,
  });

  static void ensureDesktopInitialized() {
    // Tidak diperlukan pada target Web.
  }

  bool _loaded = false;
  int _nextKaryawanId = 1;
  int _nextJadwalId = 1;
  int _nextPresensiId = 1;
  int _nextTukarShiftId = 1;

  final List<Shift> _shifts = const [
    Shift(id: 1, nama: 'Pagi', jamMulai: '07:00', jamSelesai: '15:00'),
    Shift(id: 2, nama: 'Siang', jamMulai: '15:00', jamSelesai: '23:00'),
    Shift(id: 3, nama: 'Malam', jamMulai: '23:00', jamSelesai: '07:00'),
  ];

  List<Karyawan> _karyawan = [];
  List<Jadwal> _jadwal = [];
  List<Presensi> _presensi = [];
  List<TukarShift> _tukarShift = [];

  void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    final raw = _localStorage.getItem(_storageKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _nextKaryawanId = (decoded['nextKaryawanId'] as int?) ?? 1;
      _nextJadwalId = (decoded['nextJadwalId'] as int?) ?? 1;
      _nextPresensiId = (decoded['nextPresensiId'] as int?) ?? 1;
      _nextTukarShiftId = (decoded['nextTukarShiftId'] as int?) ?? 1;

      _karyawan = ((decoded['karyawan'] as List?) ?? const [])
          .map((e) => Karyawan.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      _jadwal = ((decoded['jadwal'] as List?) ?? const [])
          .map((e) => Jadwal.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      _presensi = ((decoded['presensi'] as List?) ?? const [])
          .map((e) => Presensi.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      _tukarShift = ((decoded['tukarShift'] as List?) ?? const [])
          .map((e) => TukarShift.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      // Abaikan jika data lama rusak, mulai bersih.
    }
  }

  void _persist() {
    final payload = {
      'nextKaryawanId': _nextKaryawanId,
      'nextJadwalId': _nextJadwalId,
      'nextPresensiId': _nextPresensiId,
      'nextTukarShiftId': _nextTukarShiftId,
      'karyawan': _karyawan.map((e) => e.toMap()).toList(),
      'jadwal': _jadwal.map((e) => e.toMap()).toList(),
      'presensi': _presensi.map((e) => e.toMap()).toList(),
      'tukarShift': _tukarShift.map((e) => e.toMap()).toList(),
    };
    _localStorage.setItem(_storageKey, jsonEncode(payload));
  }

  Future<void> close() async {}

  // ===================== KARYAWAN =====================

  Future<List<Karyawan>> getAllKaryawan() async {
    _ensureLoaded();
    final list = List<Karyawan>.from(_karyawan)
      ..sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
    return list;
  }

  Future<Karyawan?> getKaryawanById(int id) async {
    _ensureLoaded();
    for (final k in _karyawan) {
      if (k.id == id) return k;
    }
    return null;
  }

  Future<int> insertKaryawan(Karyawan karyawan) async {
    _ensureLoaded();
    final id = _nextKaryawanId++;
    _karyawan.add(karyawan.copyWith(id: id));
    _persist();
    return id;
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    _ensureLoaded();
    final idx = _karyawan.indexWhere((k) => k.id == karyawan.id);
    if (idx == -1) return 0;
    _karyawan[idx] = karyawan;
    _persist();
    return 1;
  }

  Future<int> deleteKaryawan(int id) async {
    _ensureLoaded();
    final before = _karyawan.length;
    _karyawan.removeWhere((k) => k.id == id);

    // Simulasi ON DELETE CASCADE
    final removedJadwalIds = _jadwal
        .where((j) => j.karyawanId == id)
        .map((j) => j.id)
        .whereType<int>()
        .toSet();
    _jadwal.removeWhere((j) => j.karyawanId == id);
    _presensi.removeWhere((p) => removedJadwalIds.contains(p.jadwalId));
    _tukarShift.removeWhere(
      (t) =>
          removedJadwalIds.contains(t.jadwalAsalId) ||
          removedJadwalIds.contains(t.jadwalTujuanId),
    );

    _persist();
    return before - _karyawan.length;
  }

  // ===================== SHIFT =====================

  Future<List<Shift>> getAllShift() async {
    _ensureLoaded();
    return List<Shift>.from(_shifts);
  }

  // ===================== JADWAL =====================

  Future<List<Jadwal>> getAllJadwal() async {
    _ensureLoaded();
    final list = List<Jadwal>.from(_jadwal)
      ..sort((a, b) {
        final cmp = a.tanggal.compareTo(b.tanggal);
        return cmp != 0 ? cmp : a.shiftId.compareTo(b.shiftId);
      });
    return list;
  }

  Future<List<Jadwal>> getJadwalByKaryawan(int karyawanId) async {
    _ensureLoaded();
    return _jadwal.where((j) => j.karyawanId == karyawanId).toList()
      ..sort((a, b) => a.tanggal.compareTo(b.tanggal));
  }

  Future<int> insertJadwal(Jadwal jadwal) async {
    _ensureLoaded();
    final id = _nextJadwalId++;
    _jadwal.add(jadwal.copyWith(id: id));
    _persist();
    return id;
  }

  Future<int> updateJadwal(Jadwal jadwal) async {
    _ensureLoaded();
    final idx = _jadwal.indexWhere((j) => j.id == jadwal.id);
    if (idx == -1) return 0;
    _jadwal[idx] = jadwal;
    _persist();
    return 1;
  }

  Future<int> deleteJadwal(int id) async {
    _ensureLoaded();
    final before = _jadwal.length;
    _jadwal.removeWhere((j) => j.id == id);
    _presensi.removeWhere((p) => p.jadwalId == id);
    _tukarShift.removeWhere((t) => t.jadwalAsalId == id || t.jadwalTujuanId == id);
    _persist();
    return before - _jadwal.length;
  }

  // ===================== PRESENSI =====================

  Future<List<Presensi>> getAllPresensi() async {
    _ensureLoaded();
    final list = List<Presensi>.from(_presensi)
      ..sort((a, b) => b.waktuMasuk.compareTo(a.waktuMasuk));
    return list;
  }

  Future<Presensi?> getPresensiByJadwalId(int jadwalId) async {
    _ensureLoaded();
    for (final p in _presensi) {
      if (p.jadwalId == jadwalId) return p;
    }
    return null;
  }

  Future<int> upsertPresensi(Presensi presensi) async {
    _ensureLoaded();
    final idx = _presensi.indexWhere((p) => p.jadwalId == presensi.jadwalId);
    if (idx == -1) {
      final id = _nextPresensiId++;
      _presensi.add(presensi.copyWith(id: id));
      _persist();
      return id;
    }
    final existing = _presensi[idx];
    _presensi[idx] = existing.copyWith(
      waktuMasuk: presensi.waktuMasuk,
      waktuKeluar: presensi.waktuKeluar,
      clearWaktuKeluar: presensi.waktuKeluar == null,
      // Pertahankan gaji_saat_itu (Asumsi #8)
      gajiSaatItu: existing.gajiSaatItu,
    );
    _persist();
    return existing.id ?? 0;
  }

  Future<int> deletePresensi(int id) async {
    _ensureLoaded();
    final before = _presensi.length;
    _presensi.removeWhere((p) => p.id == id);
    _persist();
    return before - _presensi.length;
  }

  // ===================== TUKAR SHIFT =====================

  Future<List<TukarShift>> getAllTukarShift() async {
    _ensureLoaded();
    final list = List<TukarShift>.from(_tukarShift)
      ..sort((a, b) => b.diajukanAt.compareTo(a.diajukanAt));
    return list;
  }

  Future<int> insertTukarShift(TukarShift tukarShift) async {
    _ensureLoaded();
    final id = _nextTukarShiftId++;
    _tukarShift.add(tukarShift.copyWith(id: id));
    _persist();
    return id;
  }

  Future<void> approveTukarShift({
    required int tukarShiftId,
    required Jadwal jadwalAsal,
    required Jadwal jadwalTujuan,
  }) async {
    _ensureLoaded();
    final idxAsal = _jadwal.indexWhere((j) => j.id == jadwalAsal.id);
    final idxTujuan = _jadwal.indexWhere((j) => j.id == jadwalTujuan.id);
    final idxSwap = _tukarShift.indexWhere((t) => t.id == tukarShiftId);

    if (idxAsal != -1 && idxTujuan != -1) {
      _jadwal[idxAsal] =
          _jadwal[idxAsal].copyWith(karyawanId: jadwalTujuan.karyawanId);
      _jadwal[idxTujuan] =
          _jadwal[idxTujuan].copyWith(karyawanId: jadwalAsal.karyawanId);
    }
    if (idxSwap != -1) {
      _tukarShift[idxSwap] = _tukarShift[idxSwap].copyWith(
        status: StatusTukarShift.disetujui,
        diputuskanAt: DateTime.now(),
      );
    }
    _persist();
  }

  Future<void> rejectTukarShift(int tukarShiftId) async {
    _ensureLoaded();
    final idx = _tukarShift.indexWhere((t) => t.id == tukarShiftId);
    if (idx != -1) {
      _tukarShift[idx] = _tukarShift[idx].copyWith(
        status: StatusTukarShift.ditolak,
        diputuskanAt: DateTime.now(),
      );
      _persist();
    }
  }

  // ===================== DEMO DATA SEEDER =====================

  Future<void> seedDemoData({DateTime? referenceDate}) async {
    final existing = await getAllKaryawan();
    if (existing.isNotEmpty) return;

    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = Formatters.mondayOfWeek(today);

    final budiId = await insertKaryawan(
      Karyawan(nama: 'Budi Santoso', gajiBulanan: 3460000, createdAt: now),
    );
    final sitiId = await insertKaryawan(
      Karyawan(nama: 'Siti Rahmawati', gajiBulanan: 3806000, createdAt: now),
    );
    final rinaId = await insertKaryawan(
      Karyawan(nama: 'Rina Wijaya', gajiBulanan: 3114000, createdAt: now),
    );
    final dewiId = await insertKaryawan(
      Karyawan(nama: 'Dewi Lestari', gajiBulanan: 3460000, createdAt: now),
    );
    final agusId = await insertKaryawan(
      Karyawan(nama: 'Agus Pratama', gajiBulanan: 3460000, createdAt: now),
    );
    final fajarId = await insertKaryawan(
      Karyawan(nama: 'Fajar Nugroho', gajiBulanan: 3114000, createdAt: now),
    );

    String dayKey(int offsetFromMonday) =>
        Formatters.formatDateKey(monday.add(Duration(days: offsetFromMonday)));

    Future<int> addJ(int karyawanId, int shiftId, int dayOffset) {
      return insertJadwal(
        Jadwal(
          karyawanId: karyawanId,
          shiftId: shiftId,
          tanggal: dayKey(dayOffset),
        ),
      );
    }

    await addJ(budiId, 2, 0);
    final budiRab = await addJ(budiId, 1, 2);
    final budiKam = await addJ(budiId, 1, 3);
    await addJ(budiId, 1, 4);
    final budiSab = await addJ(budiId, 1, 5);
    final budiMin = await addJ(budiId, 2, 6);

    await addJ(sitiId, 1, 0);
    await addJ(sitiId, 1, 1);
    await addJ(sitiId, 2, 2);
    await addJ(sitiId, 2, 3);
    final sitiSab = await addJ(sitiId, 2, 5);
    await addJ(sitiId, 1, 6);

    await addJ(rinaId, 1, 0);
    await addJ(rinaId, 1, 1);
    await addJ(rinaId, 1, 3);
    final rinaSab = await addJ(rinaId, 1, 5);
    final rinaMin = await addJ(rinaId, 1, 6);

    await addJ(dewiId, 3, 0);
    await addJ(dewiId, 3, 1);
    await addJ(dewiId, 3, 3);
    final dewiJum = await addJ(dewiId, 3, 4);
    await addJ(dewiId, 3, 5);
    final dewiNextMon = await addJ(dewiId, 3, 7);

    await addJ(agusId, 2, 1);
    await addJ(agusId, 2, 2);
    await addJ(agusId, 2, 4);
    await addJ(agusId, 2, 5);
    final agusNextMon = await addJ(agusId, 1, 7);

    await addJ(fajarId, 3, 2);
    await addJ(fajarId, 3, 5);
    await addJ(fajarId, 3, 6);

    final rabDate = monday.add(const Duration(days: 2));
    final kamDate = monday.add(const Duration(days: 3));
    final jumDate = monday.add(const Duration(days: 4));
    final sabDate = monday.add(const Duration(days: 5));

    await upsertPresensi(
      Presensi(
        jadwalId: budiRab,
        waktuMasuk: DateTime(rabDate.year, rabDate.month, rabDate.day, 7, 0),
        waktuKeluar: DateTime(rabDate.year, rabDate.month, rabDate.day, 15, 0),
        gajiSaatItu: 3460000,
      ),
    );
    await upsertPresensi(
      Presensi(
        jadwalId: budiKam,
        waktuMasuk: DateTime(kamDate.year, kamDate.month, kamDate.day, 7, 0),
        waktuKeluar: DateTime(kamDate.year, kamDate.month, kamDate.day, 16, 30),
        gajiSaatItu: 3460000,
      ),
    );
    await upsertPresensi(
      Presensi(
        jadwalId: budiSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 7, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 18, 0),
        gajiSaatItu: 3460000,
      ),
    );
    await upsertPresensi(
      Presensi(
        jadwalId: rinaSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 7, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 15, 0),
        gajiSaatItu: 3114000,
      ),
    );
    await upsertPresensi(
      Presensi(
        jadwalId: sitiSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 14, 55),
        waktuKeluar: null,
        gajiSaatItu: 3806000,
      ),
    );
    await upsertPresensi(
      Presensi(
        jadwalId: dewiJum,
        waktuMasuk: DateTime(jumDate.year, jumDate.month, jumDate.day, 23, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 8, 0),
        gajiSaatItu: 3460000,
      ),
    );

    await insertTukarShift(
      TukarShift(
        jadwalAsalId: rinaMin,
        jadwalTujuanId: budiMin,
        status: StatusTukarShift.menunggu,
        diajukanAt: now.subtract(const Duration(hours: 3)),
      ),
    );

    await addJ(dewiId, 3, 6);
    await insertTukarShift(
      TukarShift(
        jadwalAsalId: dewiNextMon,
        jadwalTujuanId: agusNextMon,
        status: StatusTukarShift.menunggu,
        diajukanAt: now.subtract(const Duration(hours: 1)),
      ),
    );
  }
}
