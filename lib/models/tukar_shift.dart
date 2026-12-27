/// Status pengajuan tukar shift sesuai ERD (`menunggu`, `disetujui`, `ditolak`).
enum StatusTukarShift {
  menunggu('menunggu'),
  disetujui('disetujui'),
  ditolak('ditolak');

  const StatusTukarShift(this.value);
  final String value;

  static StatusTukarShift fromString(String raw) {
    return StatusTukarShift.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => StatusTukarShift.menunggu,
    );
  }

  String get label {
    switch (this) {
      case StatusTukarShift.menunggu:
        return 'Menunggu';
      case StatusTukarShift.disetujui:
        return 'Disetujui';
      case StatusTukarShift.ditolak:
        return 'Ditolak';
    }
  }
}

/// Model entitas `tukar_shift` (fitur bonus B1) sesuai ERD.
class TukarShift {
  final int? id;
  final int jadwalAsalId;
  final int jadwalTujuanId;
  final StatusTukarShift status;
  final DateTime diajukanAt;
  final DateTime? diputuskanAt;

  const TukarShift({
    this.id,
    required this.jadwalAsalId,
    required this.jadwalTujuanId,
    required this.status,
    required this.diajukanAt,
    this.diputuskanAt,
  });

  factory TukarShift.fromMap(Map<String, dynamic> map) {
    return TukarShift(
      id: map['id'] as int?,
      jadwalAsalId: map['jadwal_asal_id'] as int,
      jadwalTujuanId: map['jadwal_tujuan_id'] as int,
      status: StatusTukarShift.fromString(map['status'] as String),
      diajukanAt: DateTime.parse(map['diajukan_at'] as String),
      diputuskanAt: map['diputuskan_at'] != null
          ? DateTime.parse(map['diputuskan_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'jadwal_asal_id': jadwalAsalId,
      'jadwal_tujuan_id': jadwalTujuanId,
      'status': status.value,
      'diajukan_at': diajukanAt.toIso8601String(),
      'diputuskan_at': diputuskanAt?.toIso8601String(),
    };
  }

  TukarShift copyWith({
    int? id,
    int? jadwalAsalId,
    int? jadwalTujuanId,
    StatusTukarShift? status,
    DateTime? diajukanAt,
    DateTime? diputuskanAt,
  }) {
    return TukarShift(
      id: id ?? this.id,
      jadwalAsalId: jadwalAsalId ?? this.jadwalAsalId,
      jadwalTujuanId: jadwalTujuanId ?? this.jadwalTujuanId,
      status: status ?? this.status,
      diajukanAt: diajukanAt ?? this.diajukanAt,
      diputuskanAt: diputuskanAt ?? this.diputuskanAt,
    );
  }
}
