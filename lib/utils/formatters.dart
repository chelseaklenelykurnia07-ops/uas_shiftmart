/// Utilitas pemformatan angka rupiah, tanggal Indonesia, dan jam 24-jam.
/// Pure Dart tanpa ketergantungan widget Flutter.
class Formatters {
  Formatters._();

  static const List<String> _dayNamesFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _dayNamesShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _dayLetters = [
    'S',
    'S',
    'R',
    'K',
    'J',
    'S',
    'M',
  ];

  static const List<String> _monthNamesShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthNamesFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Format rupiah sesuai design system: `Rp110.000`, `Rp3.460.000`, `Rp0`.
  static String formatRupiah(num amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return '${isNegative ? '-' : ''}Rp$buffer';
  }

  /// Format tanggal ISO pendek untuk kolom SQLite: `YYYY-MM-DD`.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parse string `YYYY-MM-DD` menjadi DateTime lokal (jam 00:00).
  static DateTime parseDateKey(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Mengembalikan tanggal Senin (00:00) dari minggu tempat [date] berada.
  /// Sesuai Asumsi #1: Satu minggu dihitung Senin sampai Minggu.
  static DateTime mondayOfWeek(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  /// Contoh: `Sabtu, 26 Des 2026`.
  static String formatFullDate(DateTime date) {
    final dayName = _dayNamesFull[date.weekday - 1];
    final monthName = _monthNamesShort[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  /// Contoh: `Sab, 26 Des 2026`.
  static String formatShortDate(DateTime date) {
    final dayName = _dayNamesShort[date.weekday - 1];
    final monthName = _monthNamesShort[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  /// Contoh: `Desember 2026`.
  static String formatMonthYear(DateTime date) {
    return '${_monthNamesFull[date.month - 1]} ${date.year}';
  }

  /// Contoh: `Senin, 21 – Minggu, 27 Des`.
  static String formatWeekRange(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    final monMonth = _monthNamesShort[monday.month - 1];
    final sunMonth = _monthNamesShort[sunday.month - 1];
    if (monday.month == sunday.month) {
      return 'Senin, ${monday.day} – Minggu, ${sunday.day} $sunMonth';
    }
    return 'Senin, ${monday.day} $monMonth – Minggu, ${sunday.day} $sunMonth';
  }

  /// Contoh: `21–27 Des 2026`.
  static String formatCompactWeekRange(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    final monMonth = _monthNamesShort[monday.month - 1];
    final sunMonth = _monthNamesShort[sunday.month - 1];
    if (monday.month == sunday.month) {
      return '${monday.day}–${sunday.day} $sunMonth ${sunday.year}';
    }
    return '${monday.day} $monMonth–${sunday.day} $sunMonth ${sunday.year}';
  }

  static String dayShortName(int weekday) => _dayNamesShort[weekday - 1];

  static String daySingleLetter(int weekday) => _dayLetters[weekday - 1];

  /// Minggu ke berapa dalam bulan (1..5).
  static String formatWeekOfMonth(DateTime monday) {
    final weekNum = ((monday.day - 1) ~/ 7) + 1;
    return 'Minggu ke-$weekNum · ${_monthNamesShort[monday.month - 1]} ${monday.year}';
  }

  /// Format jam 24-jam: `07:00`.
  static String formatTimeHHmm(DateTime dateTime) {
    final h = dateTime.hour.toString().padLeft(2, '0');
    final m = dateTime.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Format angka desimal jam dengan koma Indonesia: `4,5 jam`, `3 jam`, `0 jam`.
  static String formatHoursDecimal(double hours) {
    if ((hours - hours.roundToDouble()).abs() < 0.005) {
      return '${hours.round()} jam';
    }
    final formatted = hours.toStringAsFixed(1).replaceAll('.', ',');
    return '$formatted jam';
  }

  /// Format durasi lengkap: `9 jam 0 menit` atau `8 jam 30 menit`.
  static String formatDurationFull(Duration duration) {
    final totalMinutes = duration.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '$hours jam $minutes menit';
  }

  /// Format inisial dari nama lengkap (maks 2 huruf): `Budi Santoso` -> `BS`.
  static String initials(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      return words.first.substring(0, words.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${words.first[0]}${words[1][0]}'.toUpperCase();
  }
}
