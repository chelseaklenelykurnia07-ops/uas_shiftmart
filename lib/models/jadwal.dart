import '../utils/formatters.dart';
import 'karyawan.dart';
import 'shift.dart';

/// Model entitas `jadwal` sesuai ERD.
class Jadwal {
  final int? id;
  final int karyawanId;
  final int shiftId;

  /// Format `YYYY-MM-DD` (tanggal mulai shift).
  final String tanggal;

  const Jadwal({
    this.id,
    required this.karyawanId,
    required this.shiftId,
    required this.tanggal,
  });

  DateTime get tanggalDate => Formatters.parseDateKey(tanggal);

  factory Jadwal.fromMap(Map<String, dynamic> map) {
    return Jadwal(
      id: map['id'] as int?,
      karyawanId: map['karyawan_id'] as int,
      shiftId: map['shift_id'] as int,
      tanggal: map['tanggal'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'karyawan_id': karyawanId,
      'shift_id': shiftId,
      'tanggal': tanggal,
    };
  }

  Jadwal copyWith({
    int? id,
    int? karyawanId,
    int? shiftId,
    String? tanggal,
  }) {
    return Jadwal(
      id: id ?? this.id,
      karyawanId: karyawanId ?? this.karyawanId,
      shiftId: shiftId ?? this.shiftId,
      tanggal: tanggal ?? this.tanggal,
    );
  }
}

/// Objek gabungan jadwal dengan entitas [Shift] (dan opsional [Karyawan])
/// untuk kebutuhan validasi aturan bisnis dan tampilan UI.
class JadwalDenganShift {
  final Jadwal jadwal;
  final Shift shift;
  final Karyawan? karyawan;

  const JadwalDenganShift({
    required this.jadwal,
    required this.shift,
    this.karyawan,
  });

  DateTime get waktuMulai => shift.startDateTimeFor(jadwal.tanggalDate);
  DateTime get waktuSelesai => shift.endDateTimeFor(jadwal.tanggalDate);
}
