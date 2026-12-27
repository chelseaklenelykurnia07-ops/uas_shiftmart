/// Model entitas `karyawan` sesuai ERD.
class Karyawan {
  final int? id;
  final String nama;
  final int gajiBulanan;
  final DateTime createdAt;

  const Karyawan({
    this.id,
    required this.nama,
    required this.gajiBulanan,
    required this.createdAt,
  });

  factory Karyawan.fromMap(Map<String, dynamic> map) {
    return Karyawan(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      gajiBulanan: map['gaji_bulanan'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'gaji_bulanan': gajiBulanan,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Karyawan copyWith({
    int? id,
    String? nama,
    int? gajiBulanan,
    DateTime? createdAt,
  }) {
    return Karyawan(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      gajiBulanan: gajiBulanan ?? this.gajiBulanan,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
