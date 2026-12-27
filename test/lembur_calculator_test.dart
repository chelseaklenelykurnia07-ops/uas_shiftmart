import 'package:flutter_test/flutter_test.dart';
import 'package:shiftmart/services/lembur_calculator.dart';

void main() {
  const calculator = LemburCalculator();

  group('LemburCalculator — Kasus Uji PRD (T1, T2, T6, T7) & Asumsi', () {
    test('T1*: Gaji Rp3.460.000 menghasilkan upah per jam Rp20.000', () {
      final upahPerJam = calculator.hitungUpahPerJam(3460000);
      expect(upahPerJam, 20000.0);
    });

    test('T2*: Lembur 3 jam dengan upah per jam Rp20.000 menghasilkan Rp110.000',
        () {
      // Jam ke-1: 1 * 1.5 * 20.000 = 30.000
      // Jam ke-2 & ke-3: 2 * 2.0 * 20.000 = 80.000
      // Total = 110.000
      final upah = calculator.hitungUpahDariJamLembur(
        jamLembur: 3.0,
        upahPerJam: 20000.0,
      );
      expect(upah, 110000);

      // Verifikasi juga lewat hitungLembur penuh (07:00 - 18:00 = 11 jam)
      final hasil = calculator.hitungLembur(
        waktuMasuk: DateTime(2026, 12, 26, 7, 0),
        waktuKeluar: DateTime(2026, 12, 26, 18, 0),
        gajiBulanan: 3460000,
      );
      expect(hasil.durasiKerja, const Duration(hours: 11));
      expect(hasil.durasiLembur, const Duration(hours: 3));
      expect(hasil.upahLembur, 110000);
    });

    test('T6: Kerja tepat 8 jam menghasilkan lembur 0 dan upah Rp0', () {
      final hasil = calculator.hitungLembur(
        waktuMasuk: DateTime(2026, 12, 23, 7, 0),
        waktuKeluar: DateTime(2026, 12, 23, 15, 0),
        gajiBulanan: 3460000,
      );
      expect(hasil.durasiKerja, const Duration(hours: 8));
      expect(hasil.durasiLembur, Duration.zero);
      expect(hasil.jamLembur, 0.0);
      expect(hasil.upahLembur, 0);
    });

    test('T7: Presensi 23:00–08:00 (lewat tengah malam) durasi 9 jam, lembur 1 jam',
        () {
      final waktu = calculator.susunWaktuPresensi(
        tanggalShift: DateTime(2026, 12, 25),
        jamMasuk: 23,
        menitMasuk: 0,
        jamKeluar: 8,
        menitKeluar: 0,
      );
      expect(waktu.lewatTengahMalam, isTrue);

      final hasil = calculator.hitungLembur(
        waktuMasuk: waktu.waktuMasuk,
        waktuKeluar: waktu.waktuKeluar,
        gajiBulanan: 3460000,
      );
      expect(hasil.durasiKerja, const Duration(hours: 9));
      expect(hasil.durasiLembur, const Duration(hours: 1));
      expect(hasil.upahLembur, 30000); // 1 * 1.5 * 20.000
    });

    test('Asumsi #4: Lembur 30 menit dihitung proporsional 0,5 x 1,5 x upah/jam',
        () {
      final hasil = calculator.hitungLembur(
        waktuMasuk: DateTime(2026, 12, 24, 7, 0),
        waktuKeluar: DateTime(2026, 12, 24, 15, 30),
        gajiBulanan: 3460000,
      );
      expect(hasil.durasiLembur, const Duration(minutes: 30));
      expect(hasil.upahLembur, 15000); // 0.5 * 1.5 * 20.000
    });

    test('Lembur 1,5 jam menghasilkan Rp50.000 (1,5x + 0,5 * 2x)', () {
      final hasil = calculator.hitungLembur(
        waktuMasuk: DateTime(2026, 12, 24, 7, 0),
        waktuKeluar: DateTime(2026, 12, 24, 16, 30),
        gajiBulanan: 3460000,
      );
      expect(hasil.upahLembur, 50000);
    });

    test('F4: Jam keluar tidak setelah jam masuk melempar ArgumentError', () {
      expect(
        () => calculator.hitungDurasiKerja(
          DateTime(2026, 12, 26, 15, 0),
          DateTime(2026, 12, 26, 15, 0),
        ),
        throwsArgumentError,
      );
    });
  });
}
