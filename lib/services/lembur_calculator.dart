import 'dart:math' as math;

import '../constants/business_rules.dart';

/// Hasil perhitungan durasi kerja, durasi lembur, dan upah lembur untuk satu hari.
class HasilLembur {
  final Duration durasiKerja;
  final Duration durasiLembur;
  final double jamLemburPertama;
  final double jamLemburBerikutnya;
  final double upahPerJam;

  /// Upah lembur dibulatkan ke rupiah terdekat (Asumsi #6).
  final int upahLembur;

  const HasilLembur({
    required this.durasiKerja,
    required this.durasiLembur,
    required this.jamLemburPertama,
    required this.jamLemburBerikutnya,
    required this.upahPerJam,
    required this.upahLembur,
  });

  double get jamKerja => durasiKerja.inMinutes / 60.0;
  double get jamLembur => durasiLembur.inMinutes / 60.0;
  bool get adaLembur => durasiLembur.inMinutes > 0;

  /// Ringkasan rumus harian yang ramah dibaca, misal:
  /// `Jam ke-1 (1,5×) + 2 jam (2×)` atau `30 mnt (1,5×)`.
  String get ringkasanTarif {
    if (!adaLembur) return 'Tidak ada lembur';
    final parts = <String>[];

    if (jamLemburPertama > 0) {
      final firstMult = _formatMultiplier(BusinessRules.firstOvertimeHourMultiplier);
      if ((jamLemburPertama - 1.0).abs() < 0.001) {
        parts.add('Jam ke-1 ($firstMult×)');
      } else {
        final menit = (jamLemburPertama * 60).round();
        parts.add('$menit mnt ($firstMult×)');
      }
    }

    if (jamLemburBerikutnya > 0) {
      final nextMult = _formatMultiplier(BusinessRules.subsequentOvertimeHourMultiplier);
      final totalMenit = (jamLemburBerikutnya * 60).round();
      if (totalMenit % 60 == 0) {
        parts.add('${totalMenit ~/ 60} jam ($nextMult×)');
      } else if (totalMenit < 60) {
        parts.add('$totalMenit mnt ($nextMult×)');
      } else {
        final jamText = jamLemburBerikutnya.toStringAsFixed(1).replaceAll('.', ',');
        parts.add('$jamText jam ($nextMult×)');
      }
    }

    return parts.join(' + ');
  }

  static String _formatMultiplier(double m) {
    if ((m - m.roundToDouble()).abs() < 0.001) {
      return m.round().toString();
    }
    return m.toString().replaceAll('.', ',');
  }
}

/// Kalkulator lembur berbasis aturan bisnis PRD (R3, R4, R5) dan Asumsi #4–#7.
/// Pure Dart tanpa widget Flutter agar mudah diuji unit test.
class LemburCalculator {
  const LemburCalculator();

  /// R4: Upah per jam = gaji bulanan / 173.
  double hitungUpahPerJam(int gajiBulanan) {
    if (gajiBulanan <= 0) {
      throw ArgumentError('Gaji bulanan harus lebih dari 0.');
    }
    return gajiBulanan / BusinessRules.hourlyWageDivisor;
  }

  /// Menghitung durasi kerja dari [waktuMasuk] hingga [waktuKeluar].
  /// Melempar [ArgumentError] jika waktu keluar tidak setelah waktu masuk.
  Duration hitungDurasiKerja(DateTime waktuMasuk, DateTime waktuKeluar) {
    if (!waktuKeluar.isAfter(waktuMasuk)) {
      throw ArgumentError('Jam keluar harus setelah jam masuk.');
    }
    return waktuKeluar.difference(waktuMasuk);
  }

  /// R5 + Asumsi #4 & #6:
  /// Menghitung upah lembur dari total jam lembur dan upah per jam,
  /// lalu membulatkan hasil harian ke rupiah terdekat.
  int hitungUpahDariJamLembur({
    required double jamLembur,
    required double upahPerJam,
  }) {
    if (jamLembur <= 0) return 0;

    final jamPertama = math.min(jamLembur, 1.0);
    final jamBerikutnya = math.max(jamLembur - 1.0, 0.0);

    final upah = (jamPertama * BusinessRules.firstOvertimeHourMultiplier +
            jamBerikutnya * BusinessRules.subsequentOvertimeHourMultiplier) *
        upahPerJam;

    return upah.round();
  }

  /// Menghitung rincian lengkap lembur untuk satu catatan presensi harian.
  HasilLembur hitungLembur({
    required DateTime waktuMasuk,
    required DateTime waktuKeluar,
    required int gajiBulanan,
  }) {
    final durasiKerja = hitungDurasiKerja(waktuMasuk, waktuKeluar);
    final batasNormalMenit = BusinessRules.normalWorkHoursPerDay * 60;
    final kelebihanMenit = math.max(0, durasiKerja.inMinutes - batasNormalMenit);
    final durasiLembur = Duration(minutes: kelebihanMenit);
    final jamLembur = kelebihanMenit / 60.0;

    final jamPertama = math.min(jamLembur, 1.0);
    final jamBerikutnya = math.max(jamLembur - 1.0, 0.0);
    final upahPerJam = hitungUpahPerJam(gajiBulanan);
    final upahLembur = hitungUpahDariJamLembur(
      jamLembur: jamLembur,
      upahPerJam: upahPerJam,
    );

    return HasilLembur(
      durasiKerja: durasiKerja,
      durasiLembur: durasiLembur,
      jamLemburPertama: jamPertama,
      jamLemburBerikutnya: jamBerikutnya,
      upahPerJam: upahPerJam,
      upahLembur: upahLembur,
    );
  }

  /// Menyusun pasangan [DateTime] masuk dan keluar dari tanggal mulai shift
  /// serta jam/menit yang dipilih pengguna.
  ///
  /// Jika jam keluar lebih kecil dari jam masuk (contoh `23:00` → `08:00`),
  /// otomatis dianggap melewati tengah malam (+1 hari).
  /// Jika jam keluar sama persis dengan jam masuk pada hari yang sama,
  /// [lewatTengahMalam] tetap `false` sehingga validasi akan menolak (durasi 0).
  ({DateTime waktuMasuk, DateTime waktuKeluar, bool lewatTengahMalam})
      susunWaktuPresensi({
    required DateTime tanggalShift,
    required int jamMasuk,
    required int menitMasuk,
    required int jamKeluar,
    required int menitKeluar,
  }) {
    final masuk = DateTime(
      tanggalShift.year,
      tanggalShift.month,
      tanggalShift.day,
      jamMasuk,
      menitMasuk,
    );

    var keluar = DateTime(
      tanggalShift.year,
      tanggalShift.month,
      tanggalShift.day,
      jamKeluar,
      menitKeluar,
    );

    final masukMenit = jamMasuk * 60 + menitMasuk;
    final keluarMenit = jamKeluar * 60 + menitKeluar;
    final lewatTengahMalam = keluarMenit < masukMenit;

    if (lewatTengahMalam) {
      keluar = keluar.add(const Duration(days: 1));
    }

    return (
      waktuMasuk: masuk,
      waktuKeluar: keluar,
      lewatTengahMalam: lewatTengahMalam,
    );
  }
}
