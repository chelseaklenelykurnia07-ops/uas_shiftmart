import 'package:flutter_test/flutter_test.dart';
import 'package:shiftmart/models/jadwal.dart';
import 'package:shiftmart/models/karyawan.dart';
import 'package:shiftmart/models/presensi.dart';
import 'package:shiftmart/models/shift.dart';
import 'package:shiftmart/models/tukar_shift.dart';
import 'package:shiftmart/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('Model serialization (fromMap & toMap)', () {
    test('Seluruh 5 model melakukan round-trip toMap -> fromMap dengan benar', () {
      final now = DateTime(2026, 12, 26, 10, 0);

      final k = Karyawan(id: 1, nama: 'Budi Santoso', gajiBulanan: 3460000, createdAt: now);
      final k2 = Karyawan.fromMap(k.toMap());
      expect(k2.id, 1);
      expect(k2.nama, 'Budi Santoso');
      expect(k2.gajiBulanan, 3460000);

      const s = Shift(id: 3, nama: 'Malam', jamMulai: '23:00', jamSelesai: '07:00');
      final s2 = Shift.fromMap(s.toMap());
      expect(s2.isOvernight, isTrue);
      expect(s2.nama, 'Malam');

      const j = Jadwal(id: 5, karyawanId: 1, shiftId: 3, tanggal: '2026-12-26');
      final j2 = Jadwal.fromMap(j.toMap());
      expect(j2.tanggal, '2026-12-26');

      final p = Presensi(
        id: 7,
        jadwalId: 5,
        waktuMasuk: DateTime(2026, 12, 26, 23, 0),
        waktuKeluar: DateTime(2026, 12, 27, 8, 0),
        gajiSaatItu: 3460000,
      );
      final p2 = Presensi.fromMap(p.toMap());
      expect(p2.gajiSaatItu, 3460000);
      expect(p2.sudahPulang, isTrue);

      final ts = TukarShift(
        id: 9,
        jadwalAsalId: 5,
        jadwalTujuanId: 6,
        status: StatusTukarShift.menunggu,
        diajukanAt: now,
      );
      final ts2 = TukarShift.fromMap(ts.toMap());
      expect(ts2.status, StatusTukarShift.menunggu);
    });
  });

  group('DatabaseService (SQLite in-memory)', () {
    late DatabaseService dbService;

    setUp(() {
      dbService = DatabaseService(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await dbService.close();
    });

    test('F2: 3 master shift terisi otomatis saat database pertama dibuka', () async {
      final shifts = await dbService.getAllShift();
      expect(shifts.length, 3);
      expect(shifts.map((s) => s.nama).toList(), ['Pagi', 'Siang', 'Malam']);
      expect(shifts[2].isOvernight, isTrue);
    });

    test('F1: Hapus karyawan ikut menghapus jadwal dan presensinya (CASCADE)', () async {
      final now = DateTime(2026, 12, 26);
      final karyawanId = await dbService.insertKaryawan(
        Karyawan(nama: 'Budi', gajiBulanan: 3460000, createdAt: now),
      );
      final jadwalId = await dbService.insertJadwal(
        Jadwal(karyawanId: karyawanId, shiftId: 1, tanggal: '2026-12-26'),
      );
      await dbService.upsertPresensi(
        Presensi(
          jadwalId: jadwalId,
          waktuMasuk: DateTime(2026, 12, 26, 7, 0),
          waktuKeluar: DateTime(2026, 12, 26, 16, 0),
          gajiSaatItu: 3460000,
        ),
      );

      await dbService.deleteKaryawan(karyawanId);

      expect(await dbService.getAllJadwal(), isEmpty);
      expect(await dbService.getAllPresensi(), isEmpty);
    });

    test('B1: Persetujuan tukar shift di tanggal sama menukar karyawan_id dalam 1 transaksi',
        () async {
      final now = DateTime(2026, 12, 26);
      final k1 = await dbService.insertKaryawan(
        Karyawan(nama: 'Rina', gajiBulanan: 3114000, createdAt: now),
      );
      final k2 = await dbService.insertKaryawan(
        Karyawan(nama: 'Budi', gajiBulanan: 3460000, createdAt: now),
      );

      final j1Id = await dbService.insertJadwal(
        Jadwal(karyawanId: k1, shiftId: 1, tanggal: '2026-12-27'),
      );
      final j2Id = await dbService.insertJadwal(
        Jadwal(karyawanId: k2, shiftId: 2, tanggal: '2026-12-27'),
      );

      final tsId = await dbService.insertTukarShift(
        TukarShift(
          jadwalAsalId: j1Id,
          jadwalTujuanId: j2Id,
          status: StatusTukarShift.menunggu,
          diajukanAt: now,
        ),
      );

      final allBefore = await dbService.getAllJadwal();
      final j1 = allBefore.firstWhere((e) => e.id == j1Id);
      final j2 = allBefore.firstWhere((e) => e.id == j2Id);

      await dbService.approveTukarShift(
        tukarShiftId: tsId,
        jadwalAsal: j1,
        jadwalTujuan: j2,
      );

      final allAfter = await dbService.getAllJadwal();
      final j1After = allAfter.firstWhere((e) => e.id == j1Id);
      final j2After = allAfter.firstWhere((e) => e.id == j2Id);

      expect(j1After.karyawanId, k2);
      expect(j2After.karyawanId, k1);

      final swaps = await dbService.getAllTukarShift();
      expect(swaps.first.status, StatusTukarShift.disetujui);
      expect(swaps.first.diputuskanAt, isNotNull);
    });
  });
}
