/// Konstanta aturan bisnis ShiftMart.
///
/// Seluruh angka aturan disimpan dalam satu berkas ini (sesuai PRD Bagian 11)
/// agar mudah diubah saat demo atau penyesuaian kebijakan toko,
/// dan perubahan tarif langsung tercermin pada perhitungan lembur.
class BusinessRules {
  BusinessRules._();

  /// R1: Jarak istirahat antar shift minimal (dalam jam).
  /// Tepat 8 jam diperbolehkan.
  static const int minRestHours = 8;

  /// R2: Maksimal hari kerja per minggu (Senin sampai Minggu).
  static const int maxWorkDaysPerWeek = 6;

  /// R3: Batas jam kerja normal per hari sebelum dihitung lembur.
  static const int normalWorkHoursPerDay = 8;

  /// R4: Pembagi gaji bulanan untuk menghitung upah per jam (gaji / 173).
  static const int hourlyWageDivisor = 173;

  /// R5: Pengali upah lembur untuk jam pertama (1,5x upah per jam).
  static const double firstOvertimeHourMultiplier = 1.5;

  /// R5: Pengali upah lembur untuk jam kedua dan seterusnya (2x upah per jam).
  static const double subsequentOvertimeHourMultiplier = 2.0;
}
