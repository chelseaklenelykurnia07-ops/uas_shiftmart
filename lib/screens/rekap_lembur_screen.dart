import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../constants/business_rules.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

enum _PeriodeRekap {
  mingguIni,
  mingguLalu,
  bulanIni,
  semua,
}

/// Layar 6: Rekap Lembur (F5 — filter periode & karyawan, total jam & upah, rincian per hari).
class RekapLemburScreen extends StatefulWidget {
  const RekapLemburScreen({super.key});

  @override
  State<RekapLemburScreen> createState() => _RekapLemburScreenState();
}

class _RekapLemburScreenState extends State<RekapLemburScreen> {
  _PeriodeRekap _periode = _PeriodeRekap.mingguIni;
  int? _selectedKaryawanId; // null = Semua Karyawan

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();

    return SafeArea(
      child: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, ShiftMartProvider provider) {
    if (provider.isLoading && provider.karyawanList.isEmpty) {
      return const ShiftMartLoadingView(message: 'Menghitung rekap lembur...');
    }

    if (provider.errorMessage != null) {
      return ShiftMartErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonday = Formatters.mondayOfWeek(today);
    final (startDate, endDate, periodeLabel) = _resolveRange(today, thisMonday);

    // Pastikan karyawan terpilih masih ada di daftar
    if (_selectedKaryawanId != null &&
        provider.findKaryawanById(_selectedKaryawanId!) == null) {
      _selectedKaryawanId = null;
    }

    final selectedKaryawan = _selectedKaryawanId != null
        ? provider.findKaryawanById(_selectedKaryawanId!)
        : null;

    final records = provider
        .daftarPresensiDetail(
          startDate: startDate,
          endDate: endDate,
          karyawanId: _selectedKaryawanId,
        )
        .where((item) => item.hasilLembur != null)
        .toList();

    final totalUpahLembur = records.fold<int>(
      0,
      (sum, item) => sum + (item.hasilLembur?.upahLembur ?? 0),
    );
    final totalJamLembur = records.fold<double>(
      0.0,
      (sum, item) => sum + (item.hasilLembur?.jamLembur ?? 0.0),
    );

    final upahPerJamLabel = selectedKaryawan != null
        ? Formatters.formatRupiah(
            provider.calculator.hitungUpahPerJam(selectedKaryawan.gajiBulanan),
          )
        : (records.isEmpty ? '–' : 'Sesuai gaji');

    final multFirst = _fmtMult(BusinessRules.firstOvertimeHourMultiplier);
    final multNext = _fmtMult(BusinessRules.subsequentOvertimeHourMultiplier);

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          // Header
          Text(
            Formatters.formatMonthYear(today),
            style: ShiftMartTheme.labelMd(
              color: ShiftMartColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text('Rekap Lembur', style: ShiftMartTheme.displayLgMobile()),
          const SizedBox(height: 20),

          // Filter Periode & Karyawan
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Periode', style: ShiftMartTheme.labelSm()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<_PeriodeRekap>(
                      initialValue: _periode,
                      isExpanded: true,
                      items: [
                        DropdownMenuItem(
                          value: _PeriodeRekap.mingguIni,
                          child: Text(
                            Formatters.formatCompactWeekRange(thisMonday),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: _PeriodeRekap.mingguLalu,
                          child: Text(
                            Formatters.formatCompactWeekRange(
                              thisMonday.subtract(const Duration(days: 7)),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: _PeriodeRekap.bulanIni,
                          child: Text(
                            Formatters.formatMonthYear(today),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const DropdownMenuItem(
                          value: _PeriodeRekap.semua,
                          child: Text('Semua Periode'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _periode = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Karyawan', style: ShiftMartTheme.labelSm()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: _selectedKaryawanId,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Karyawan'),
                        ),
                        for (final k in provider.karyawanList)
                          DropdownMenuItem<int?>(
                            value: k.id,
                            child: Text(
                              k.nama,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _selectedKaryawanId = v),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Kartu Ringkasan Total Upah Lembur (Indigo)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ShiftMartColors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Upah Lembur · ${selectedKaryawan?.nama ?? 'Semua Karyawan'}',
                            style: ShiftMartTheme.labelMd(
                              color: ShiftMartColors.onPrimaryContainer
                                  .withValues(alpha: 0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Formatters.formatRupiah(totalUpahLembur),
                            style: ShiftMartTheme.displayLgMobile(
                              color: ShiftMartColors.onPrimaryContainer,
                            ).copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: ShiftMartColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.payments_outlined,
                        color: ShiftMartColors.onPrimary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(
                  height: 1,
                  color: ShiftMartColors.primary.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Jam Lembur',
                            style: ShiftMartTheme.bodySm(
                              color: ShiftMartColors.onPrimaryContainer
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Formatters.formatHoursDecimal(totalJamLembur),
                            style: ShiftMartTheme.titleLg(
                              color: ShiftMartColors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upah / Jam (÷ ${BusinessRules.hourlyWageDivisor})',
                            style: ShiftMartTheme.bodySm(
                              color: ShiftMartColors.onPrimaryContainer
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            upahPerJamLabel,
                            style: ShiftMartTheme.titleLg(
                              color: ShiftMartColors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Rincian Per Hari
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Rincian Per Hari', style: ShiftMartTheme.titleLg()),
              Text(
                'Tarif $multFirst× & $multNext×',
                style: ShiftMartTheme.bodySm(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (records.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'Belum Ada Data Rekap',
              description:
                  'Belum ada presensi selesai (jam masuk & pulang) pada periode $periodeLabel.',
            )
          else
            Column(
              children: [
                for (final item in records) ...[
                  _DailyOvertimeCard(
                    item: item,
                    showEmployeeName: _selectedKaryawanId == null,
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
        ],
      ),
    );
  }

  (DateTime?, DateTime?, String) _resolveRange(
    DateTime today,
    DateTime thisMonday,
  ) {
    switch (_periode) {
      case _PeriodeRekap.mingguIni:
        final sunday = thisMonday.add(const Duration(days: 6));
        return (
          thisMonday,
          sunday,
          Formatters.formatCompactWeekRange(thisMonday),
        );
      case _PeriodeRekap.mingguLalu:
        final lastMonday = thisMonday.subtract(const Duration(days: 7));
        final lastSunday = lastMonday.add(const Duration(days: 6));
        return (
          lastMonday,
          lastSunday,
          Formatters.formatCompactWeekRange(lastMonday),
        );
      case _PeriodeRekap.bulanIni:
        final start = DateTime(today.year, today.month, 1);
        final end = DateTime(today.year, today.month + 1, 0);
        return (start, end, Formatters.formatMonthYear(today));
      case _PeriodeRekap.semua:
        return (null, null, 'semua periode');
    }
  }

  static String _fmtMult(double value) {
    if ((value - value.roundToDouble()).abs() < 0.001) {
      return value.round().toString();
    }
    return value.toString().replaceAll('.', ',');
  }
}

class _DailyOvertimeCard extends StatelessWidget {
  final PresensiDetail item;
  final bool showEmployeeName;

  const _DailyOvertimeCard({
    required this.item,
    required this.showEmployeeName,
  });

  @override
  Widget build(BuildContext context) {
    final hasil = item.hasilLembur!;
    final masukText = Formatters.formatTimeHHmm(item.presensi.waktuMasuk);
    final keluarText = Formatters.formatTimeHHmm(item.presensi.waktuKeluar!);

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showEmployeeName
                          ? '${item.karyawan.nama} · ${Formatters.formatShortDate(item.jadwal.tanggalDate)}'
                          : Formatters.formatShortDate(item.jadwal.tanggalDate),
                      style: ShiftMartTheme.titleMd(),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Shift ${item.shift.nama} · $masukText – $keluarText (${Formatters.formatHoursDecimal(hasil.jamKerja)})',
                      style: ShiftMartTheme.bodySm(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (hasil.adaLembur)
                Text(
                  Formatters.formatRupiah(hasil.upahLembur),
                  style: ShiftMartTheme.monoMd(
                    color: ShiftMartColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                const ShiftMartBadge(
                  label: 'Rp0',
                  tone: ShiftMartBadgeTone.success,
                ),
            ],
          ),
          if (hasil.adaLembur) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: ShiftMartColors.outlineVariant),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    hasil.ringkasanTarif,
                    style: ShiftMartTheme.bodySm(),
                  ),
                ),
                ShiftMartBadge(
                  label: '${Formatters.formatHoursDecimal(hasil.jamLembur)} lembur',
                  tone: ShiftMartBadgeTone.warning,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
