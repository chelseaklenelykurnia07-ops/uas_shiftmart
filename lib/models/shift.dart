/// Model entitas `shift` sesuai ERD.
///
/// Data awal:
/// - 1: Pagi (07:00–15:00)
/// - 2: Siang (15:00–23:00)
/// - 3: Malam (23:00–07:00, berakhir di hari berikutnya)
class Shift {
  final int id;
  final String nama;
  final String jamMulai; // HH:mm
  final String jamSelesai; // HH:mm

  const Shift({
    required this.id,
    required this.nama,
    required this.jamMulai,
    required this.jamSelesai,
  });

  factory Shift.fromMap(Map<String, dynamic> map) {
    return Shift(
      id: map['id'] as int,
      nama: map['nama'] as String,
      jamMulai: map['jam_mulai'] as String,
      jamSelesai: map['jam_selesai'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
    };
  }

  /// Apakah shift berakhir pada hari berikutnya (misal Malam 23:00–07:00).
  bool get isOvernight => _toMinutes(jamSelesai) <= _toMinutes(jamMulai);

  /// Waktu mulai penuh untuk tanggal mulai shift tertentu.
  DateTime startDateTimeFor(DateTime tanggalMulai) {
    final parts = jamMulai.split(':');
    return DateTime(
      tanggalMulai.year,
      tanggalMulai.month,
      tanggalMulai.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Waktu selesai penuh untuk tanggal mulai shift tertentu.
  /// Jika [isOvernight], berakhir pada tanggal + 1 hari.
  DateTime endDateTimeFor(DateTime tanggalMulai) {
    final parts = jamSelesai.split(':');
    final endDate = isOvernight
        ? DateTime(tanggalMulai.year, tanggalMulai.month, tanggalMulai.day)
            .add(const Duration(days: 1))
        : DateTime(tanggalMulai.year, tanggalMulai.month, tanggalMulai.day);
    return DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Kode singkat satu huruf untuk matriks jadwal mingguan (`P`, `S`, `M`).
  String get shortCode => nama.isNotEmpty ? nama[0].toUpperCase() : '?';

  /// Rentang jam standar: `07:00–15:00`.
  String get rangeLabel => '$jamMulai–$jamSelesai';

  static int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
