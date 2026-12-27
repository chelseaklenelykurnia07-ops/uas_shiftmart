import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../constants/business_rules.dart';
import '../models/jadwal.dart';
import '../models/karyawan.dart';
import '../models/shift.dart';
import '../providers/shiftmart_provider.dart';
import '../services/jadwal_validator.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

/// Layar 4: Jadwal Mingguan (F3 — tabel Senin–Minggu per karyawan, validasi R1 & R2).
class JadwalMingguanScreen extends StatefulWidget {
  const JadwalMingguanScreen({super.key});

  @override
  State<JadwalMingguanScreen> createState() => _JadwalMingguanScreenState();
}

class _JadwalMingguanScreenState extends State<JadwalMingguanScreen> {
  late DateTime _selectedDate;
  late DateTime _weekMonday;
  ValidationResult? _lastViolation;

  static const _avatarPalettes = [
    (ShiftMartColors.secondaryContainer, ShiftMartColors.onSecondaryContainer),
    (ShiftMartColors.infoContainer, ShiftMartColors.onInfoContainer),
    (ShiftMartColors.warningContainer, ShiftMartColors.onWarningContainer),
    (ShiftMartColors.successContainer, ShiftMartColors.onSuccessContainer),
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekMonday = Formatters.mondayOfWeek(_selectedDate);
  }

  void _shiftWeek(int deltaWeeks) {
    setState(() {
      _weekMonday = _weekMonday.add(Duration(days: 7 * deltaWeeks));
      _selectedDate = _selectedDate.add(Duration(days: 7 * deltaWeeks));
      _lastViolation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();

    return SafeArea(
      child: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, ShiftMartProvider provider) {
    if (provider.isLoading && provider.karyawanList.isEmpty) {
      return const ShiftMartLoadingView(message: 'Memuat jadwal mingguan...');
    }

    if (provider.errorMessage != null) {
      return ShiftMartErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    final weekDates = List.generate(
      7,
      (index) => _weekMonday.add(Duration(days: index)),
    );

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formatters.formatWeekRange(_weekMonday),
                    style: ShiftMartTheme.labelMd(
                      color: ShiftMartColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Jadwal Mingguan',
                    style: ShiftMartTheme.displayLgMobile(),
                  ),
                ],
              ),
              CircleIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Tambah jadwal shift',
                onPressed: provider.karyawanList.isEmpty
                    ? () => context.push('/karyawan/tambah')
                    : () => _openQuickAddSheet(context, provider),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Week Switcher & Day Strip
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ShiftMartColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ShiftMartColors.outlineVariant),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _WeekNavButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => _shiftWeek(-1),
                    ),
                    Text(
                      Formatters.formatWeekOfMonth(_weekMonday),
                      style: ShiftMartTheme.titleMd(),
                    ),
                    _WeekNavButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () => _shiftWeek(1),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final day in weekDates) ...[
                      Expanded(
                        child: _DayStripChip(
                          date: day,
                          selected: Formatters.formatDateKey(day) ==
                              Formatters.formatDateKey(_selectedDate),
                          onTap: () => setState(() => _selectedDate = day),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: ShiftMartColors.outlineVariant),
                const SizedBox(height: 10),
                // Shift Legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final s in provider.shiftList)
                      _LegendDot(
                        color: ShiftVisualStyle.forShiftName(s.nama).dotColor,
                        label:
                            '${s.nama} ${s.jamMulai.substring(0, 2)}–${s.jamSelesai.substring(0, 2)}',
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Banner pelanggaran aturan jadwal (muncul jika R1/R2 dilanggar)
          if (_lastViolation != null && !_lastViolation!.valid) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ShiftMartColors.errorContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_rounded,
                    color: ShiftMartColors.onErrorContainer,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _lastViolation!.judul ?? 'Jadwal Ditolak',
                          style: ShiftMartTheme.labelLg(
                            color: ShiftMartColors.onErrorContainer,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _lastViolation!.alasan ?? '',
                          style: ShiftMartTheme.bodySm(
                            color: ShiftMartColors.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _lastViolation = null),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: ShiftMartColors.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),

          // Matriks Shift Karyawan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Matriks Shift Karyawan', style: ShiftMartTheme.titleLg()),
              Text('Ketuk sel untuk ubah', style: ShiftMartTheme.bodySm()),
            ],
          ),
          const SizedBox(height: 12),

          if (provider.karyawanList.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.calendar_month_outlined,
              title: 'Belum Ada Karyawan untuk Dijadwalkan',
              description:
                  'Tambahkan karyawan terlebih dahulu agar Anda dapat menyusun jadwal shift Senin–Minggu.',
              actionLabel: 'Tambah Karyawan',
              onAction: () => context.push('/karyawan/tambah'),
            )
          else
            Column(
              children: [
                for (int i = 0; i < provider.karyawanList.length; i++) ...[
                  _EmployeeWeekMatrixCard(
                    karyawan: provider.karyawanList[i],
                    palette: _avatarPalettes[i % _avatarPalettes.length],
                    weekDates: weekDates,
                    selectedDate: _selectedDate,
                    workDaysCount: provider.jumlahHariKerjaMinggu(
                      provider.karyawanList[i].id!,
                      _weekMonday,
                    ),
                    scheduleLookup: (day) =>
                        provider.findJadwalKaryawanPadaTanggal(
                      provider.karyawanList[i].id!,
                      day,
                    ),
                    onTapCell: (day, existing) => _openShiftPickerSheet(
                      context: context,
                      provider: provider,
                      karyawan: provider.karyawanList[i],
                      date: day,
                      existing: existing,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
        ],
      ),
    );
  }

  /// Bottom sheet untuk memilih/mengubah/menghapus shift pada satu sel (karyawan + tanggal).
  Future<void> _openShiftPickerSheet({
    required BuildContext context,
    required ShiftMartProvider provider,
    required Karyawan karyawan,
    required DateTime date,
    required JadwalDenganShift? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ShiftMartColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ShiftMartColors.outlineVariant,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(karyawan.nama, style: ShiftMartTheme.titleLg()),
                Text(
                  Formatters.formatFullDate(date),
                  style: ShiftMartTheme.bodySm(),
                ),
                const SizedBox(height: 16),
                for (final shift in provider.shiftList) ...[
                  _ShiftOptionTile(
                    shift: shift,
                    isSelected: existing?.shift.id == shift.id,
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      final result = await provider.simpanJadwal(
                        karyawanId: karyawan.id!,
                        shiftId: shift.id,
                        tanggal: date,
                        existingJadwalId: existing?.jadwal.id,
                      );
                      if (!mounted) return;
                      if (result.valid) {
                        setState(() => _lastViolation = null);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Shift ${shift.nama} untuk ${karyawan.nama} disimpan.',
                            ),
                          ),
                        );
                      } else {
                        setState(() => _lastViolation = result);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                if (existing != null && existing.jadwal.id != null) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ShiftMartColors.error,
                        side: const BorderSide(color: ShiftMartColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final err =
                            await provider.hapusJadwal(existing.jadwal.id!);
                        if (!mounted) return;
                        setState(() => _lastViolation = null);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ??
                                  'Jadwal ${karyawan.nama} pada ${Formatters.formatShortDate(date)} dihapus (Libur).',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus Jadwal (Jadikan Libur)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// Tombol `+` di kanan atas untuk tambah jadwal cepat dengan memilih karyawan & shift.
  Future<void> _openQuickAddSheet(
    BuildContext context,
    ShiftMartProvider provider,
  ) async {
    int selectedKaryawanId = provider.karyawanList.first.id!;
    int selectedShiftId = provider.shiftList.first.id;
    DateTime pickedDate = _selectedDate;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ShiftMartColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tambah Jadwal Shift', style: ShiftMartTheme.titleLg()),
                    const SizedBox(height: 16),
                    Text('Karyawan', style: ShiftMartTheme.labelMd()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: selectedKaryawanId,
                      items: provider.karyawanList
                          .map((k) => DropdownMenuItem(
                                value: k.id!,
                                child: Text(k.nama),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedKaryawanId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text('Tanggal Shift', style: ShiftMartTheme.labelMd()),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final chosen = await showDatePicker(
                          context: ctx,
                          initialDate: pickedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (chosen != null) {
                          setModalState(() => pickedDate = chosen);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(Formatters.formatFullDate(pickedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Pilih Shift', style: ShiftMartTheme.labelMd()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: selectedShiftId,
                      items: provider.shiftList
                          .map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text('Shift ${s.nama} (${s.rangeLabel})'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedShiftId = v);
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final existing = provider
                              .findJadwalKaryawanPadaTanggal(
                            selectedKaryawanId,
                            pickedDate,
                          );
                          Navigator.of(ctx).pop();
                          final result = await provider.simpanJadwal(
                            karyawanId: selectedKaryawanId,
                            shiftId: selectedShiftId,
                            tanggal: pickedDate,
                            existingJadwalId: existing?.jadwal.id,
                          );
                          if (!mounted) return;
                          setState(() {
                            _selectedDate = pickedDate;
                            _weekMonday = Formatters.mondayOfWeek(pickedDate);
                            _lastViolation = result.valid ? null : result;
                          });
                          if (result.valid) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Jadwal shift berhasil disimpan.'),
                              ),
                            );
                          }
                        },
                        child: const Text('Simpan Jadwal'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WeekNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _WeekNavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ShiftMartColors.surfaceContainerLow,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 20, color: ShiftMartColors.onSurface),
        ),
      ),
    );
  }
}

class _DayStripChip extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  const _DayStripChip({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected ? ShiftMartColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  Formatters.dayShortName(date.weekday),
                  style: ShiftMartTheme.labelSm(
                    color: selected
                        ? ShiftMartColors.onPrimary
                        : ShiftMartColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${date.day}',
                  style: ShiftMartTheme.labelLg(
                    color: selected
                        ? ShiftMartColors.onPrimary
                        : ShiftMartColors.onSurface,
                  ).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: ShiftMartTheme.bodySm()),
      ],
    );
  }
}

class _EmployeeWeekMatrixCard extends StatelessWidget {
  final Karyawan karyawan;
  final (Color, Color) palette;
  final List<DateTime> weekDates;
  final DateTime selectedDate;
  final int workDaysCount;
  final JadwalDenganShift? Function(DateTime date) scheduleLookup;
  final void Function(DateTime date, JadwalDenganShift? existing) onTapCell;

  const _EmployeeWeekMatrixCard({
    required this.karyawan,
    required this.palette,
    required this.weekDates,
    required this.selectedDate,
    required this.workDaysCount,
    required this.scheduleLookup,
    required this.onTapCell,
  });

  @override
  Widget build(BuildContext context) {
    final totalHours = workDaysCount * BusinessRules.normalWorkHoursPerDay;
    final isAtLimit = workDaysCount >= BusinessRules.maxWorkDaysPerWeek;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.$1,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  Formatters.initials(karyawan.nama),
                  style: ShiftMartTheme.labelMd(color: palette.$2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(karyawan.nama, style: ShiftMartTheme.titleMd()),
                    Text(
                      '$workDaysCount hari kerja · $totalHours jam',
                      style: ShiftMartTheme.bodySm(),
                    ),
                  ],
                ),
              ),
              ShiftMartBadge(
                label: isAtLimit
                    ? 'Maks $workDaysCount/${BusinessRules.maxWorkDaysPerWeek}'
                    : 'Sesuai',
                tone: isAtLimit
                    ? ShiftMartBadgeTone.warning
                    : ShiftMartBadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final day in weekDates) ...[
                Expanded(
                  child: _buildDayCell(day),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayCell(DateTime day) {
    final existing = scheduleLookup(day);
    final isSelectedDay = Formatters.formatDateKey(day) ==
        Formatters.formatDateKey(selectedDate);

    final Color bg;
    final Color fg;
    final String code;

    if (existing == null) {
      bg = ShiftMartColors.surfaceContainerHigh;
      fg = ShiftMartColors.onSurfaceVariant;
      code = '–';
    } else {
      final style = ShiftVisualStyle.forShiftName(existing.shift.nama);
      bg = style.containerColor;
      fg = style.onContainerColor;
      code = existing.shift.shortCode;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Text(
            Formatters.daySingleLetter(day.weekday),
            style: ShiftMartTheme.labelSm(
              color: isSelectedDay
                  ? ShiftMartColors.primary
                  : ShiftMartColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Material(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => onTapCell(day, existing),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: isSelectedDay
                      ? Border.all(color: ShiftMartColors.primary, width: 1.8)
                      : null,
                ),
                child: Text(
                  code,
                  style: ShiftMartTheme.labelMd(color: fg),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftOptionTile extends StatelessWidget {
  final Shift shift;
  final bool isSelected;
  final VoidCallback onTap;

  const _ShiftOptionTile({
    required this.shift,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = ShiftVisualStyle.forShiftName(shift.nama);

    return Material(
      color: isSelected
          ? ShiftMartColors.surfaceContainerLow
          : ShiftMartColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? ShiftMartColors.primary
                  : ShiftMartColors.outlineVariant,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: style.containerColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    Icon(style.icon, size: 18, color: style.onContainerColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Shift ${shift.nama}', style: ShiftMartTheme.titleMd()),
                    Text(
                      '${shift.rangeLabel}${shift.isOvernight ? ' (+1 hari)' : ''}',
                      style: ShiftMartTheme.monoMd(
                        color: ShiftMartColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: ShiftMartColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
