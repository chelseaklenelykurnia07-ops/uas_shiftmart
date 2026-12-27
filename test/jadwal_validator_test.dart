import 'package:flutter_test/flutter_test.dart';
import 'package:shiftmart/models/jadwal.dart';
import 'package:shiftmart/models/shift.dart';
import 'package:shiftmart/services/jadwal_validator.dart';

void main() {
  const validator = JadwalValidator();

  const shiftPagi =
      Shift(id: 1, nama: 'Pagi', jamMulai: '07:00', jamSelesai: '15:00');
  const shiftSiang =
      Shift(id: 2, nama: 'Siang', jamMulai: '15:00', jamSelesai: '23:00');
  const shiftMalam =
      Shift(id: 3, nama: 'Malam', jamMulai: '23:00', jamSelesai: '07:00');

  JadwalDenganShift buatJadwal({
    int? id,
    required int karyawanId,
    required Shift shift,
    required String tanggal,
  }) {
    return JadwalDenganShift(
      jadwal: Jadwal(
        id: id,
        karyawanId: karyawanId,
        shiftId: shift.id,
        tanggal: tanggal,
      ),
      shift: shift,
    );
  }

  group('JadwalValidator — Kasus Uji PRD (T3, T4, T5) & Tukar Shift (B1)', () {
    test('T3*: Malam (selesai 07:00) lalu Pagi (mulai 07:00) di hari yg sama ditolak',
        () {
      // Shift Malam mulai 25 Des 23:00 -> selesai 26 Des 07:00
      final eksisting = [
        buatJadwal(id: 1, karyawanId: 1, shift: shiftMalam, tanggal: '2026-12-25'),
      ];
      // Shift Pagi mulai 26 Des 07:00 -> jeda 0 jam (< 8 jam)
      final kandidat =
          buatJadwal(karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-26');

      final result = validator.validateJadwal(
        kandidat: kandidat,
        jadwalEksistingKaryawan: eksisting,
        namaKaryawan: 'Dewi Lestari',
      );

      expect(result.valid, isFalse);
      expect(result.alasan, contains('0 jam'));
    });

    test('T4*: Dijadwalkan 7 hari dalam satu minggu (Senin–Minggu) ditolak', () {
      // Senin 21 Des s.d. Sabtu 26 Des = sudah 6 hari kerja
      final eksisting = [
        buatJadwal(id: 1, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-21'),
        buatJadwal(id: 2, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-22'),
        buatJadwal(id: 3, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-23'),
        buatJadwal(id: 4, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-24'),
        buatJadwal(id: 5, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-25'),
        buatJadwal(id: 6, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-26'),
      ];
      // Hari ke-7: Minggu 27 Des
      final kandidat =
          buatJadwal(karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-27');

      final result = validator.validateJadwal(
        kandidat: kandidat,
        jadwalEksistingKaryawan: eksisting,
        namaKaryawan: 'Siti Rahmawati',
      );

      expect(result.valid, isFalse);
      expect(result.alasan, contains('6 hari'));
    });

    test('T5: Siang (selesai 23:00) lalu Pagi besoknya (07:00) diterima (tepat 8 jam)',
        () {
      final eksisting = [
        buatJadwal(id: 1, karyawanId: 1, shift: shiftSiang, tanggal: '2026-12-26'),
      ];
      final kandidat =
          buatJadwal(karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-27');

      final result = validator.validateJadwal(
        kandidat: kandidat,
        jadwalEksistingKaryawan: eksisting,
        namaKaryawan: 'Siti Rahmawati',
      );

      expect(result.valid, isTrue);
    });

    test('Asumsi #3: Shift ganda pada tanggal yang sama ditolak', () {
      final eksisting = [
        buatJadwal(id: 1, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-26'),
      ];
      final kandidat =
          buatJadwal(karyawanId: 1, shift: shiftMalam, tanggal: '2026-12-26');

      final result = validator.validateJadwal(
        kandidat: kandidat,
        jadwalEksistingKaryawan: eksisting,
      );

      expect(result.valid, isFalse);
    });

    test('B1: Tukar shift valid untuk kedua karyawan diterima', () {
      final rinaMin =
          buatJadwal(id: 10, karyawanId: 1, shift: shiftPagi, tanggal: '2026-12-27');
      final budiMin =
          buatJadwal(id: 11, karyawanId: 2, shift: shiftSiang, tanggal: '2026-12-27');

      final result = validator.validateTukarShift(
        jadwalAsal: rinaMin,
        jadwalTujuan: budiMin,
        semuaJadwalKaryawanAsal: [rinaMin],
        semuaJadwalKaryawanTujuan: [budiMin],
        namaKaryawanAsal: 'Rina',
        namaKaryawanTujuan: 'Budi',
      );

      expect(result.valid, isTrue);
    });

    test('B1: Tukar shift yang membuat istirahat < 8 jam bagi salah satu karyawan ditolak',
        () {
      // Dewi punya Malam pada Minggu 27 Des (selesai Senin 28 Des 07:00) + Malam Senin 28 Des
      final dewiMin =
          buatJadwal(id: 20, karyawanId: 1, shift: shiftMalam, tanggal: '2026-12-27');
      final dewiSen =
          buatJadwal(id: 21, karyawanId: 1, shift: shiftMalam, tanggal: '2026-12-28');
      // Agus punya Pagi pada Senin 28 Des (mulai 07:00)
      final agusSen =
          buatJadwal(id: 22, karyawanId: 2, shift: shiftPagi, tanggal: '2026-12-28');

      final result = validator.validateTukarShift(
        jadwalAsal: dewiSen,
        jadwalTujuan: agusSen,
        semuaJadwalKaryawanAsal: [dewiMin, dewiSen],
        semuaJadwalKaryawanTujuan: [agusSen],
        namaKaryawanAsal: 'Dewi Lestari',
        namaKaryawanTujuan: 'Agus Pratama',
      );

      expect(result.valid, isFalse);
      expect(result.alasan, contains('Dewi Lestari'));
    });
  });
}
