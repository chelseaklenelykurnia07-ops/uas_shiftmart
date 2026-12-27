import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/jadwal.dart';
import '../models/karyawan.dart';
import '../models/presensi.dart';
import '../models/shift.dart';
import '../models/tukar_shift.dart';
import '../utils/formatters.dart';

/// Layanan penyimpanan lokal SQLite (`sqflite`) sesuai ERD ShiftMart.
///
/// Mengaktifkan `PRAGMA foreign_keys = ON` agar `ON DELETE CASCADE` berjalan,
/// dan mengisi otomatis 3 master shift (Pagi, Siang, Malam) saat DB pertama dibuat.
class DatabaseService {
  static const String defaultDbName = 'shiftmart.db';
  static const int _dbVersion = 1;

  final DatabaseFactory? _customFactory;
  final String? _customPath;

  Database? _database;

  DatabaseService({
    DatabaseFactory? databaseFactoryOverride,
    String? databasePathOverride,
  })  : _customFactory = databaseFactoryOverride,
        _customPath = databasePathOverride;

  /// Inisialisasi FFI secara otomatis ketika dijalankan di desktop (Windows/Linux/macOS).
  static void ensureDesktopInitialized() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final factory = _customFactory ?? databaseFactory;
    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final databasesDir = await factory.getDatabasesPath();
      dbPath = p.join(databasesDir, defaultDbName);
    }

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createTables(db);
          await _seedMasterShifts(db);
        },
      ),
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        gaji_bulanan INTEGER NOT NULL CHECK(gaji_bulanan > 0),
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE shift (
        id INTEGER PRIMARY KEY,
        nama TEXT NOT NULL UNIQUE,
        jam_mulai TEXT NOT NULL,
        jam_selesai TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE jadwal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        karyawan_id INTEGER NOT NULL,
        shift_id INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        UNIQUE (karyawan_id, tanggal),
        FOREIGN KEY (karyawan_id) REFERENCES karyawan(id) ON DELETE CASCADE,
        FOREIGN KEY (shift_id) REFERENCES shift(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE presensi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jadwal_id INTEGER NOT NULL UNIQUE,
        waktu_masuk TEXT NOT NULL,
        waktu_keluar TEXT,
        gaji_saat_itu INTEGER NOT NULL,
        FOREIGN KEY (jadwal_id) REFERENCES jadwal(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tukar_shift (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jadwal_asal_id INTEGER NOT NULL,
        jadwal_tujuan_id INTEGER NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('menunggu', 'disetujui', 'ditolak')),
        diajukan_at TEXT NOT NULL,
        diputuskan_at TEXT,
        FOREIGN KEY (jadwal_asal_id) REFERENCES jadwal(id) ON DELETE CASCADE,
        FOREIGN KEY (jadwal_tujuan_id) REFERENCES jadwal(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_jadwal_tanggal ON jadwal(tanggal)');
    await db.execute('CREATE INDEX idx_jadwal_karyawan ON jadwal(karyawan_id)');
  }

  /// F2: Master shift terisi otomatis saat aplikasi pertama dibuka.
  Future<void> _seedMasterShifts(Database db) async {
    const masterShifts = [
      Shift(id: 1, nama: 'Pagi', jamMulai: '07:00', jamSelesai: '15:00'),
      Shift(id: 2, nama: 'Siang', jamMulai: '15:00', jamSelesai: '23:00'),
      Shift(id: 3, nama: 'Malam', jamMulai: '23:00', jamSelesai: '07:00'),
    ];
    for (final shift in masterShifts) {
      await db.insert(
        'shift',
        shift.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }

  // ===================== KARYAWAN =====================

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await database;
    final rows = await db.query('karyawan', orderBy: 'nama ASC');
    return rows.map(Karyawan.fromMap).toList();
  }

  Future<Karyawan?> getKaryawanById(int id) async {
    final db = await database;
    final rows = await db.query(
      'karyawan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Karyawan.fromMap(rows.first);
  }

  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await database;
    return db.insert('karyawan', karyawan.toMap());
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await database;
    return db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await database;
    return db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // ===================== SHIFT =====================

  Future<List<Shift>> getAllShift() async {
    final db = await database;
    final rows = await db.query('shift', orderBy: 'id ASC');
    return rows.map(Shift.fromMap).toList();
  }

  // ===================== JADWAL =====================

  Future<List<Jadwal>> getAllJadwal() async {
    final db = await database;
    final rows = await db.query('jadwal', orderBy: 'tanggal ASC, shift_id ASC');
    return rows.map(Jadwal.fromMap).toList();
  }

  Future<List<Jadwal>> getJadwalByKaryawan(int karyawanId) async {
    final db = await database;
    final rows = await db.query(
      'jadwal',
      where: 'karyawan_id = ?',
      whereArgs: [karyawanId],
      orderBy: 'tanggal ASC',
    );
    return rows.map(Jadwal.fromMap).toList();
  }

  Future<int> insertJadwal(Jadwal jadwal) async {
    final db = await database;
    return db.insert('jadwal', jadwal.toMap());
  }

  Future<int> updateJadwal(Jadwal jadwal) async {
    final db = await database;
    return db.update(
      'jadwal',
      jadwal.toMap(),
      where: 'id = ?',
      whereArgs: [jadwal.id],
    );
  }

  Future<int> deleteJadwal(int id) async {
    final db = await database;
    return db.delete('jadwal', where: 'id = ?', whereArgs: [id]);
  }

  // ===================== PRESENSI =====================

  Future<List<Presensi>> getAllPresensi() async {
    final db = await database;
    final rows = await db.query('presensi', orderBy: 'waktu_masuk DESC');
    return rows.map(Presensi.fromMap).toList();
  }

  Future<Presensi?> getPresensiByJadwalId(int jadwalId) async {
    final db = await database;
    final rows = await db.query(
      'presensi',
      where: 'jadwal_id = ?',
      whereArgs: [jadwalId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Presensi.fromMap(rows.first);
  }

  /// Menyimpan presensi baru atau memperbarui presensi eksisting untuk `jadwal_id`.
  Future<int> upsertPresensi(Presensi presensi) async {
    final db = await database;
    final existing = await getPresensiByJadwalId(presensi.jadwalId);
    if (existing == null) {
      return db.insert('presensi', presensi.toMap());
    }
    return db.update(
      'presensi',
      {
        'waktu_masuk': presensi.waktuMasuk.toIso8601String(),
        'waktu_keluar': presensi.waktuKeluar?.toIso8601String(),
        // Pertahankan gaji_saat_itu yang tercatat pertama kali (Asumsi #8)
        'gaji_saat_itu': existing.gajiSaatItu,
      },
      where: 'id = ?',
      whereArgs: [existing.id],
    );
  }

  Future<int> deletePresensi(int id) async {
    final db = await database;
    return db.delete('presensi', where: 'id = ?', whereArgs: [id]);
  }

  // ===================== TUKAR SHIFT (BONUS B1) =====================

  Future<List<TukarShift>> getAllTukarShift() async {
    final db = await database;
    final rows = await db.query('tukar_shift', orderBy: 'diajukan_at DESC');
    return rows.map(TukarShift.fromMap).toList();
  }

  Future<int> insertTukarShift(TukarShift tukarShift) async {
    final db = await database;
    return db.insert('tukar_shift', tukarShift.toMap());
  }

  /// Menyetujui pengajuan tukar shift dan menukar `karyawan_id` pada kedua
  /// jadwal secara atomik dalam satu transaksi SQLite (sesuai ERD).
  Future<void> approveTukarShift({
    required int tukarShiftId,
    required Jadwal jadwalAsal,
    required Jadwal jadwalTujuan,
  }) async {
    final db = await database;
    final nowIso = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // Gunakan tanggal sementara agar UNIQUE (karyawan_id, tanggal) tidak
      // gagal saat menukar dua shift yang jatuh di tanggal yang sama.
      await txn.update(
        'jadwal',
        {'tanggal': '__swap_tmp_${jadwalAsal.id}'},
        where: 'id = ?',
        whereArgs: [jadwalAsal.id],
      );

      await txn.update(
        'jadwal',
        {'karyawan_id': jadwalAsal.karyawanId},
        where: 'id = ?',
        whereArgs: [jadwalTujuan.id],
      );

      await txn.update(
        'jadwal',
        {
          'karyawan_id': jadwalTujuan.karyawanId,
          'tanggal': jadwalAsal.tanggal,
        },
        where: 'id = ?',
        whereArgs: [jadwalAsal.id],
      );

      await txn.update(
        'tukar_shift',
        {
          'status': StatusTukarShift.disetujui.value,
          'diputuskan_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [tukarShiftId],
      );
    });
  }

  Future<void> rejectTukarShift(int tukarShiftId) async {
    final db = await database;
    await db.update(
      'tukar_shift',
      {
        'status': StatusTukarShift.ditolak.value,
        'diputuskan_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [tukarShiftId],
    );
  }

  // ===================== DEMO DATA SEEDER =====================

  /// Mengisi data contoh yang realistis (sesuai mockup Stitch & kasus uji PRD)
  /// hanya ketika database karyawan masih kosong.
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

    // Helper simpan jadwal & kembalikan id
    Future<int> addJ(int karyawanId, int shiftId, int dayOffset) {
      return insertJadwal(
        Jadwal(
          karyawanId: karyawanId,
          shiftId: shiftId,
          tanggal: dayKey(dayOffset),
        ),
      );
    }

    // Minggu ini (0=Sen, 1=Sel, 2=Rab, 3=Kam, 4=Jum, 5=Sab, 6=Min)
    // Budi Santoso (5 hari kerja): Sen Siang, Rab Pagi, Kam Pagi, Jum Pagi, Sab Pagi
    await addJ(budiId, 2, 0);
    final budiRab = await addJ(budiId, 1, 2);
    final budiKam = await addJ(budiId, 1, 3);
    await addJ(budiId, 1, 4);
    final budiSab = await addJ(budiId, 1, 5);
    final budiMin = await addJ(budiId, 2, 6); // Siang Minggu (untuk tukar shift valid)

    // Siti Rahmawati (6 hari kerja): Sen Pagi, Sel Pagi, Rab Siang, Kam Siang, Sab Siang, Min Pagi
    await addJ(sitiId, 1, 0);
    await addJ(sitiId, 1, 1);
    await addJ(sitiId, 2, 2);
    await addJ(sitiId, 2, 3);
    final sitiSab = await addJ(sitiId, 2, 5);
    await addJ(sitiId, 1, 6);

    // Rina Wijaya (5 hari kerja): Sen Pagi, Sel Pagi, Kam Pagi, Sab Pagi, Min Pagi
    await addJ(rinaId, 1, 0);
    await addJ(rinaId, 1, 1);
    await addJ(rinaId, 1, 3);
    final rinaSab = await addJ(rinaId, 1, 5);
    final rinaMin = await addJ(rinaId, 1, 6);

    // Dewi Lestari (5 hari kerja Malam): Sen, Sel, Kam, Jum, Sab Malam + Sen minggu depan Malam
    await addJ(dewiId, 3, 0);
    await addJ(dewiId, 3, 1);
    await addJ(dewiId, 3, 3);
    final dewiJum = await addJ(dewiId, 3, 4);
    await addJ(dewiId, 3, 5);
    final dewiNextMon = await addJ(dewiId, 3, 7);

    // Agus Pratama: Sel Siang, Rab Siang, Jum Siang, Sab Siang, Min Malam, Sen depan Pagi
    await addJ(agusId, 2, 1);
    await addJ(agusId, 2, 2);
    await addJ(agusId, 2, 4);
    await addJ(agusId, 2, 5);
    final agusNextMon = await addJ(agusId, 1, 7);

    // Fajar Nugroho: Rab Malam, Sab Malam, Min Malam
    await addJ(fajarId, 3, 2);
    await addJ(fajarId, 3, 5);
    await addJ(fajarId, 3, 6);

    // Presensi contoh (mencakup T2: 3 jam lembur = Rp110.000, T6: 8 jam = Rp0, T7: 23:00-08:00 = 9 jam)
    final rabDate = monday.add(const Duration(days: 2));
    final kamDate = monday.add(const Duration(days: 3));
    final jumDate = monday.add(const Duration(days: 4));
    final sabDate = monday.add(const Duration(days: 5));

    // Budi Rabu: 07:00-15:00 (8 jam -> lembur 0, T6)
    await upsertPresensi(
      Presensi(
        jadwalId: budiRab,
        waktuMasuk: DateTime(rabDate.year, rabDate.month, rabDate.day, 7, 0),
        waktuKeluar: DateTime(rabDate.year, rabDate.month, rabDate.day, 15, 0),
        gajiSaatItu: 3460000,
      ),
    );
    // Budi Kamis: 07:00-16:30 (9,5 jam -> lembur 1,5 jam = Rp50.000)
    await upsertPresensi(
      Presensi(
        jadwalId: budiKam,
        waktuMasuk: DateTime(kamDate.year, kamDate.month, kamDate.day, 7, 0),
        waktuKeluar: DateTime(kamDate.year, kamDate.month, kamDate.day, 16, 30),
        gajiSaatItu: 3460000,
      ),
    );
    // Budi Sabtu: 07:00-18:00 (11 jam -> lembur 3 jam = Rp110.000, T2)
    await upsertPresensi(
      Presensi(
        jadwalId: budiSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 7, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 18, 0),
        gajiSaatItu: 3460000,
      ),
    );
    // Rina Sabtu: 07:00-15:00 (8 jam -> lembur 0)
    await upsertPresensi(
      Presensi(
        jadwalId: rinaSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 7, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 15, 0),
        gajiSaatItu: 3114000,
      ),
    );
    // Siti Sabtu: masuk 14:55, belum pulang (Sedang Kerja)
    await upsertPresensi(
      Presensi(
        jadwalId: sitiSab,
        waktuMasuk: DateTime(sabDate.year, sabDate.month, sabDate.day, 14, 55),
        waktuKeluar: null,
        gajiSaatItu: 3806000,
      ),
    );
    // Dewi Jumat: 23:00-08:00 (+1 hari) -> 9 jam, lembur 1 jam (T7)
    await upsertPresensi(
      Presensi(
        jadwalId: dewiJum,
        waktuMasuk: DateTime(jumDate.year, jumDate.month, jumDate.day, 23, 0),
        waktuKeluar: DateTime(sabDate.year, sabDate.month, sabDate.day, 8, 0),
        gajiSaatItu: 3460000,
      ),
    );

    // 2 Pengajuan Tukar Shift (1 valid, 1 melanggar aturan R1 saat divalidasi ulang)
    // Valid: Rina (Min Pagi) <-> Budi (Min Siang)
    await insertTukarShift(
      TukarShift(
        jadwalAsalId: rinaMin,
        jadwalTujuanId: budiMin,
        status: StatusTukarShift.menunggu,
        diajukanAt: now.subtract(const Duration(hours: 3)),
      ),
    );

    // Konflik R1: Dewi (Sen depan Malam) <-> Agus (Sen depan Pagi),
    // atau agar benar-benar bentrok R1 untuk Dewi: Dewi punya Malam di Sabtu (selesai Minggu 07:00),
    // jika kita tambahkan Dewi Minggu Malam (selesai Senin 07:00), lalu tukar dengan Agus Senin Pagi (07:00) -> jeda 0 jam!
    await addJ(dewiId, 3, 6); // Dewi Minggu Malam (23:00-07:00 Senin)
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
