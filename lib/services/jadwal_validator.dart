import '../constants/business_rules.dart';
import '../models/jadwal.dart';
import '../utils/formatters.dart';

/// Hasil validasi aturan bisnis jadwal shift.
class ValidationResult {
  final bool valid;
  final String? judul;
  final String? alasan;

  const ValidationResult._({
    required this.valid,
    this.judul,
    this.alasan,
  });

  const ValidationResult.ok() : this._(valid: true);

  const ValidationResult.gagal({
    required String judul,
    required String alasan,
  }) : this._(valid: false, judul: judul, alasan: alasan);
}

/// Validator aturan jadwal shift (R1, R2, dan Asumsi #1–#3).
/// Pure Dart tanpa ketergantungan widget Flutter.
class JadwalValidator {
  const JadwalValidator();

  /// Memvalidasi penambahan atau perubahan satu jadwal milik seorang karyawan.
  ///
  /// - [kandidat]: jadwal baru (lengkap dengan informasi [Shift]).
  /// - [jadwalEksistingKaryawan]: semua jadwal eksisting milik karyawan tersebut.
  /// - [ignoreJadwalId]: ID jadwal yang sedang diubah (diabaikan agar tidak bentrok
  ///   dengan dirinya sendiri).
  /// - [namaKaryawan]: opsional, untuk memperjelas pesan error.
  ValidationResult validateJadwal({
    required JadwalDenganShift kandidat,
    required List<JadwalDenganShift> jadwalEksistingKaryawan,
    int? ignoreJadwalId,
    String? namaKaryawan,
  }) {
    final subjek = namaKaryawan ?? kandidat.karyawan?.nama ?? 'Karyawan';

    // Saring jadwal lain milik karyawan yang sama (kecuali jadwal yg sedang diedit).
    final lainnya = jadwalEksistingKaryawan.where((item) {
      if (item.jadwal.karyawanId != kandidat.jadwal.karyawanId) return false;
      if (ignoreJadwalId != null && item.jadwal.id == ignoreJadwalId) {
        return false;
      }
      return true;
    }).toList();

    // 1. Asumsi #3: Satu karyawan hanya boleh punya satu shift per tanggal mulai.
    for (final item in lainnya) {
      if (item.jadwal.tanggal == kandidat.jadwal.tanggal) {
        return ValidationResult.gagal(
          judul: 'Jadwal Ditolak (Shift Ganda di Tanggal Sama)',
          alasan:
              '$subjek sudah memiliki Shift ${item.shift.nama} pada ${Formatters.formatShortDate(kandidat.jadwal.tanggalDate)}.',
        );
      }
    }

    // 2. R2 + Asumsi #1: Maksimal 6 hari kerja per minggu (Senin–Minggu).
    final seninKandidat = Formatters.mondayOfWeek(kandidat.jadwal.tanggalDate);
    final mingguKandidat = seninKandidat.add(const Duration(days: 6));

    final tanggalMingguIni = <String>{kandidat.jadwal.tanggal};
    for (final item in lainnya) {
      final tgl = item.jadwal.tanggalDate;
      if (!tgl.isBefore(seninKandidat) && !tgl.isAfter(mingguKandidat)) {
        tanggalMingguIni.add(item.jadwal.tanggal);
      }
    }

    if (tanggalMingguIni.length > BusinessRules.maxWorkDaysPerWeek) {
      return ValidationResult.gagal(
        judul:
            'Jadwal Ditolak (Maksimal ${BusinessRules.maxWorkDaysPerWeek} Hari Kerja)',
        alasan:
            '$subjek sudah dijadwalkan ${BusinessRules.maxWorkDaysPerWeek} hari pada minggu ${Formatters.formatWeekRange(seninKandidat)}. Karyawan wajib libur minimal 1 hari per minggu.',
      );
    }

    // 3. R1: Jarak istirahat antar shift minimal 8 jam (tepat 8 jam diperbolehkan).
    final minRestMinutes = BusinessRules.minRestHours * 60;
    final kandidatMulai = kandidat.waktuMulai;
    final kandidatSelesai = kandidat.waktuSelesai;

    for (final item in lainnya) {
      final eksistingMulai = item.waktuMulai;
      final eksistingSelesai = item.waktuSelesai;

      // Cek apakah waktunya tumpang tindih (overlap)
      final overlap = kandidatMulai.isBefore(eksistingSelesai) &&
          eksistingMulai.isBefore(kandidatSelesai);
      if (overlap) {
        return ValidationResult.gagal(
          judul:
              'Jadwal Ditolak (Aturan Istirahat ${BusinessRules.minRestHours} Jam)',
          alasan:
              '$subjek memiliki Shift ${item.shift.nama} (${item.shift.rangeLabel}) yang tumpang tindih dengan Shift ${kandidat.shift.nama}.',
        );
      }

      // Kasus A: shift eksisting selesai sebelum/saat kandidat dimulai
      if (!eksistingSelesai.isAfter(kandidatMulai)) {
        final jedaMenit = kandidatMulai.difference(eksistingSelesai).inMinutes;
        if (jedaMenit < minRestMinutes) {
          final jedaLabel = _formatJeda(jedaMenit);
          return ValidationResult.gagal(
            judul:
                'Jadwal Ditolak (Aturan Istirahat ${BusinessRules.minRestHours} Jam)',
            alasan:
                '$subjek dijadwalkan Shift ${item.shift.nama} (selesai ${item.shift.jamSelesai}) sehingga jarak istirahat ke Shift ${kandidat.shift.nama} (${kandidat.shift.jamMulai}) hanya $jedaLabel (minimal ${BusinessRules.minRestHours} jam).',
          );
        }
      }

      // Kasus B: kandidat selesai sebelum/saat shift eksisting dimulai
      if (!kandidatSelesai.isAfter(eksistingMulai)) {
        final jedaMenit = eksistingMulai.difference(kandidatSelesai).inMinutes;
        if (jedaMenit < minRestMinutes) {
          final jedaLabel = _formatJeda(jedaMenit);
          return ValidationResult.gagal(
            judul:
                'Jadwal Ditolak (Aturan Istirahat ${BusinessRules.minRestHours} Jam)',
            alasan:
                'Jarak istirahat $subjek dari Shift ${kandidat.shift.nama} (selesai ${kandidat.shift.jamSelesai}) ke Shift ${item.shift.nama} berikutnya (${item.shift.jamMulai}) hanya $jedaLabel (minimal ${BusinessRules.minRestHours} jam).',
          );
        }
      }
    }

    return const ValidationResult.ok();
  }

  /// Memvalidasi fitur bonus B1 (Tukar Shift) untuk kedua karyawan sekaligus.
  ///
  /// Saat disetujui:
  /// - Karyawan Asal melepas [jadwalAsal] dan menerima [jadwalTujuan].
  /// - Karyawan Tujuan melepas [jadwalTujuan] dan menerima [jadwalAsal].
  ValidationResult validateTukarShift({
    required JadwalDenganShift jadwalAsal,
    required JadwalDenganShift jadwalTujuan,
    required List<JadwalDenganShift> semuaJadwalKaryawanAsal,
    required List<JadwalDenganShift> semuaJadwalKaryawanTujuan,
    String? namaKaryawanAsal,
    String? namaKaryawanTujuan,
  }) {
    if (jadwalAsal.jadwal.id == jadwalTujuan.jadwal.id) {
      return const ValidationResult.gagal(
        judul: 'Tukar Shift Tidak Valid',
        alasan: 'Jadwal asal dan jadwal tujuan tidak boleh sama.',
      );
    }

    if (jadwalAsal.jadwal.karyawanId == jadwalTujuan.jadwal.karyawanId) {
      return const ValidationResult.gagal(
        judul: 'Tukar Shift Tidak Valid',
        alasan: 'Tukar shift harus melibatkan dua karyawan yang berbeda.',
      );
    }

    final namaAsal =
        namaKaryawanAsal ?? jadwalAsal.karyawan?.nama ?? 'Karyawan Asal';
    final namaTujuan =
        namaKaryawanTujuan ?? jadwalTujuan.karyawan?.nama ?? 'Karyawan Tujuan';

    // Simulasi 1: Karyawan Asal mengambil jadwalTujuan (menggantikan jadwalAsal)
    final kandidatUntukAsal = JadwalDenganShift(
      jadwal: jadwalTujuan.jadwal.copyWith(
        karyawanId: jadwalAsal.jadwal.karyawanId,
      ),
      shift: jadwalTujuan.shift,
      karyawan: jadwalAsal.karyawan,
    );

    final hasilAsal = validateJadwal(
      kandidat: kandidatUntukAsal,
      jadwalEksistingKaryawan: semuaJadwalKaryawanAsal,
      ignoreJadwalId: jadwalAsal.jadwal.id,
      namaKaryawan: namaAsal,
    );
    if (!hasilAsal.valid) {
      return ValidationResult.gagal(
        judul: hasilAsal.judul ?? 'Tukar Shift Melanggar Aturan',
        alasan: 'Untuk $namaAsal: ${hasilAsal.alasan}',
      );
    }

    // Simulasi 2: Karyawan Tujuan mengambil jadwalAsal (menggantikan jadwalTujuan)
    final kandidatUntukTujuan = JadwalDenganShift(
      jadwal: jadwalAsal.jadwal.copyWith(
        karyawanId: jadwalTujuan.jadwal.karyawanId,
      ),
      shift: jadwalAsal.shift,
      karyawan: jadwalTujuan.karyawan,
    );

    final hasilTujuan = validateJadwal(
      kandidat: kandidatUntukTujuan,
      jadwalEksistingKaryawan: semuaJadwalKaryawanTujuan,
      ignoreJadwalId: jadwalTujuan.jadwal.id,
      namaKaryawan: namaTujuan,
    );
    if (!hasilTujuan.valid) {
      return ValidationResult.gagal(
        judul: hasilTujuan.judul ?? 'Tukar Shift Melanggar Aturan',
        alasan: 'Untuk $namaTujuan: ${hasilTujuan.alasan}',
      );
    }

    return const ValidationResult.ok();
  }

  static String _formatJeda(int menit) {
    if (menit == 0) return '0 jam';
    final jam = menit ~/ 60;
    final sisaMenit = menit % 60;
    if (sisaMenit == 0) return '$jam jam';
    if (jam == 0) return '$sisaMenit menit';
    return '$jam jam $sisaMenit menit';
  }
}
