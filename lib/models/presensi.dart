/// Model entitas `presensi` sesuai ERD.
///
/// Jam lembur dan upah lembur TIDAK disimpan di tabel ini, melainkan dihitung
/// dinamis oleh `LemburCalculator` menggunakan `gajiSaatItu`.
class Presensi {
  final int? id;
  final int jadwalId;
  final DateTime waktuMasuk;
  final DateTime? waktuKeluar;
  final int gajiSaatItu;

  const Presensi({
    this.id,
    required this.jadwalId,
    required this.waktuMasuk,
    this.waktuKeluar,
    required this.gajiSaatItu,
  });

  bool get sudahPulang => waktuKeluar != null;

  factory Presensi.fromMap(Map<String, dynamic> map) {
    return Presensi(
      id: map['id'] as int?,
      jadwalId: map['jadwal_id'] as int,
      waktuMasuk: DateTime.parse(map['waktu_masuk'] as String),
      waktuKeluar: map['waktu_keluar'] != null
          ? DateTime.parse(map['waktu_keluar'] as String)
          : null,
      gajiSaatItu: map['gaji_saat_itu'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'jadwal_id': jadwalId,
      'waktu_masuk': waktuMasuk.toIso8601String(),
      'waktu_keluar': waktuKeluar?.toIso8601String(),
      'gaji_saat_itu': gajiSaatItu,
    };
  }

  Presensi copyWith({
    int? id,
    int? jadwalId,
    DateTime? waktuMasuk,
    DateTime? waktuKeluar,
    bool clearWaktuKeluar = false,
    int? gajiSaatItu,
  }) {
    return Presensi(
      id: id ?? this.id,
      jadwalId: jadwalId ?? this.jadwalId,
      waktuMasuk: waktuMasuk ?? this.waktuMasuk,
      waktuKeluar: clearWaktuKeluar ? null : (waktuKeluar ?? this.waktuKeluar),
      gajiSaatItu: gajiSaatItu ?? this.gajiSaatItu,
    );
  }
}
