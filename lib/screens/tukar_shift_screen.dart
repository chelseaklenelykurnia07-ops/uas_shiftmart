import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../constants/business_rules.dart';
import '../models/jadwal.dart';
import '../models/tukar_shift.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

/// Layar 7: Tukar Shift (Fitur Bonus B1 — pengajuan, filter status, validasi ulang R1 & R2).
class TukarShiftScreen extends StatefulWidget {
  const TukarShiftScreen({super.key});

  @override
  State<TukarShiftScreen> createState() => _TukarShiftScreenState();
}

class _TukarShiftScreenState extends State<TukarShiftScreen> {
  StatusTukarShift _selectedFilter = StatusTukarShift.menunggu;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();
    final allItems = provider.daftarTukarShiftDetail();
    final filtered =
        allItems.where((e) => e.tukarShift.status == _selectedFilter).toList();

    final countMenunggu = allItems
        .where((e) => e.tukarShift.status == StatusTukarShift.menunggu)
        .length;
    final countDisetujui = allItems
        .where((e) => e.tukarShift.status == StatusTukarShift.disetujui)
        .length;
    final countDitolak = allItems
        .where((e) => e.tukarShift.status == StatusTukarShift.ditolak)
        .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali ke Beranda',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/beranda');
                      }
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tukar Shift', style: ShiftMartTheme.headlineLg()),
                        Text(
                          'Pengajuan & persetujuan atasan',
                          style: ShiftMartTheme.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Ajukan tukar shift baru',
                    onPressed: () => _openCreateSwapSheet(context, provider),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _buildBody(
                context,
                provider,
                filtered,
                countMenunggu,
                countDisetujui,
                countDitolak,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ShiftMartProvider provider,
    List<TukarShiftDetail> filtered,
    int countMenunggu,
    int countDisetujui,
    int countDitolak,
  ) {
    if (provider.isLoading && provider.jadwalList.isEmpty) {
      return const ShiftMartLoadingView(
        message: 'Memuat pengajuan tukar shift...',
      );
    }

    if (provider.errorMessage != null) {
      return ShiftMartErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // Status Filter Pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'Menunggu ($countMenunggu)',
                  selected: _selectedFilter == StatusTukarShift.menunggu,
                  onTap: () =>
                      setState(() => _selectedFilter = StatusTukarShift.menunggu),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Disetujui ($countDisetujui)',
                  selected: _selectedFilter == StatusTukarShift.disetujui,
                  onTap: () => setState(
                    () => _selectedFilter = StatusTukarShift.disetujui,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Ditolak ($countDitolak)',
                  selected: _selectedFilter == StatusTukarShift.ditolak,
                  onTap: () =>
                      setState(() => _selectedFilter = StatusTukarShift.ditolak),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            _selectedFilter == StatusTukarShift.menunggu
                ? 'Menunggu Persetujuan'
                : _selectedFilter == StatusTukarShift.disetujui
                    ? 'Pengajuan Disetujui'
                    : 'Pengajuan Ditolak',
            style: ShiftMartTheme.titleLg(),
          ),
          const SizedBox(height: 12),

          if (filtered.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.swap_horiz_rounded,
              title: 'Belum Ada Pengajuan ${_selectedFilter.label}',
              description: _selectedFilter == StatusTukarShift.menunggu
                  ? 'Tekan tombol + di kanan atas untuk mengajukan pertukaran shift antar dua karyawan.'
                  : 'Riwayat pengajuan berstatus ${_selectedFilter.label.toLowerCase()} akan tampil di sini.',
              actionLabel: _selectedFilter == StatusTukarShift.menunggu
                  ? 'Ajukan Tukar Shift'
                  : null,
              onAction: _selectedFilter == StatusTukarShift.menunggu
                  ? () => _openCreateSwapSheet(context, provider)
                  : null,
            )
          else
            Column(
              children: [
                for (final item in filtered) ...[
                  _TukarShiftCard(
                    detail: item,
                    onApprove: () async {
                      final res = await provider
                          .setujuiTukarShift(item.tukarShift.id!);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.valid
                                ? 'Tukar shift disetujui dan jadwal kedua karyawan telah ditukar.'
                                : (res.alasan ?? 'Tukar shift melanggar aturan.'),
                          ),
                        ),
                      );
                    },
                    onReject: () async {
                      final err =
                          await provider.tolakTukarShift(item.tukarShift.id!);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ?? 'Pengajuan tukar shift ditolak.',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _openCreateSwapSheet(
    BuildContext context,
    ShiftMartProvider provider,
  ) async {
    final allSchedules = <JadwalDenganShift>[];
    for (final j in provider.jadwalList) {
      final k = provider.findKaryawanById(j.karyawanId);
      final s = provider.findShiftById(j.shiftId);
      if (k != null && s != null) {
        allSchedules.add(JadwalDenganShift(jadwal: j, shift: s, karyawan: k));
      }
    }

    if (allSchedules.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Minimal perlu 2 jadwal dari karyawan berbeda untuk mengajukan tukar shift.',
          ),
        ),
      );
      return;
    }

    int asalId = allSchedules.first.jadwal.id!;
    final differentEmployee = allSchedules.where(
      (j) => j.jadwal.karyawanId != allSchedules.first.jadwal.karyawanId,
    );
    int tujuanId = differentEmployee.isNotEmpty
        ? differentEmployee.first.jadwal.id!
        : allSchedules[1].jadwal.id!;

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
            final asal = allSchedules.firstWhere((e) => e.jadwal.id == asalId);
            final tujuan =
                allSchedules.firstWhere((e) => e.jadwal.id == tujuanId);
            final previewValidation = provider.validator.validateTukarShift(
              jadwalAsal: asal,
              jadwalTujuan: tujuan,
              semuaJadwalKaryawanAsal: provider
                  .jadwalDenganShiftUntukKaryawan(asal.jadwal.karyawanId),
              semuaJadwalKaryawanTujuan: provider
                  .jadwalDenganShiftUntukKaryawan(tujuan.jadwal.karyawanId),
              namaKaryawanAsal: asal.karyawan?.nama,
              namaKaryawanTujuan: tujuan.karyawan?.nama,
            );

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ajukan Tukar Shift', style: ShiftMartTheme.titleLg()),
                    const SizedBox(height: 16),
                    Text('Jadwal Asal', style: ShiftMartTheme.labelMd()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: asalId,
                      isExpanded: true,
                      items: allSchedules
                          .map((item) => DropdownMenuItem(
                                value: item.jadwal.id!,
                                child: Text(
                                  '${item.karyawan?.nama} · ${Formatters.formatShortDate(item.jadwal.tanggalDate)} (${item.shift.nama})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => asalId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text('Jadwal Tujuan', style: ShiftMartTheme.labelMd()),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: tujuanId,
                      isExpanded: true,
                      items: allSchedules
                          .map((item) => DropdownMenuItem(
                                value: item.jadwal.id!,
                                child: Text(
                                  '${item.karyawan?.nama} · ${Formatters.formatShortDate(item.jadwal.tanggalDate)} (${item.shift.nama})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => tujuanId = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: previewValidation.valid
                            ? ShiftMartColors.successContainer
                            : ShiftMartColors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            previewValidation.valid
                                ? Icons.check_circle_outline_rounded
                                : Icons.warning_amber_rounded,
                            size: 18,
                            color: previewValidation.valid
                                ? ShiftMartColors.onSuccessContainer
                                : ShiftMartColors.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              previewValidation.valid
                                  ? 'Pratinjau valid: keduanya memenuhi aturan istirahat ${BusinessRules.minRestHours} jam & maks ${BusinessRules.maxWorkDaysPerWeek} hari kerja.'
                                  : (previewValidation.alasan ??
                                      'Pengajuan melanggar aturan jadwal.'),
                              style: ShiftMartTheme.bodySm(
                                color: previewValidation.valid
                                    ? ShiftMartColors.onSuccessContainer
                                    : ShiftMartColors.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: asal.jadwal.karyawanId ==
                                tujuan.jadwal.karyawanId
                            ? null
                            : () async {
                                Navigator.of(ctx).pop();
                                final err = await provider.ajukanTukarShift(
                                  jadwalAsalId: asalId,
                                  jadwalTujuanId: tujuanId,
                                );
                                if (!mounted) return;
                                setState(
                                  () => _selectedFilter =
                                      StatusTukarShift.menunggu,
                                );
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      err ??
                                          'Pengajuan tukar shift berhasil dibuat.',
                                    ),
                                  ),
                                );
                              },
                        child: const Text('Ajukan Tukar Shift'),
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? ShiftMartColors.primary
          : ShiftMartColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9999),
            border: selected
                ? null
                : Border.all(color: ShiftMartColors.outlineVariant),
          ),
          child: Text(
            label,
            style: ShiftMartTheme.labelMd(
              color: selected
                  ? ShiftMartColors.onPrimary
                  : ShiftMartColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _TukarShiftCard extends StatelessWidget {
  final TukarShiftDetail detail;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _TukarShiftCard({
    required this.detail,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final status = detail.tukarShift.status;
    final badgeTone = switch (status) {
      StatusTukarShift.menunggu => ShiftMartBadgeTone.warning,
      StatusTukarShift.disetujui => ShiftMartBadgeTone.success,
      StatusTukarShift.ditolak => ShiftMartBadgeTone.error,
    };

    final namaAsal = detail.jadwalAsal.karyawan?.nama ?? '-';
    final namaTujuan = detail.jadwalTujuan.karyawan?.nama ?? '-';
    final sameDate = detail.jadwalAsal.jadwal.tanggal ==
        detail.jadwalTujuan.jadwal.tanggal;
    final dateSubtitle = sameDate
        ? Formatters.formatShortDate(detail.jadwalAsal.jadwal.tanggalDate)
        : '${Formatters.formatShortDate(detail.jadwalAsal.jadwal.tanggalDate)} ↔ ${Formatters.formatShortDate(detail.jadwalTujuan.jadwal.tanggalDate)}';

    final isPending = status == StatusTukarShift.menunggu;
    final canApprove = isPending && detail.validasiTerbaru.valid;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftMartColors.outlineVariant),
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
                      '$namaAsal ↔ $namaTujuan',
                      style: ShiftMartTheme.titleMd(),
                    ),
                    const SizedBox(height: 2),
                    Text(dateSubtitle, style: ShiftMartTheme.bodySm()),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ShiftMartBadge(label: status.label, tone: badgeTone),
            ],
          ),
          const SizedBox(height: 12),

          // Detail Jadwal Asal & Tujuan
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ShiftMartColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jadwal Asal', style: ShiftMartTheme.labelSm()),
                      const SizedBox(height: 2),
                      Text(
                        '${namaAsal.split(' ').first} · ${detail.jadwalAsal.shift.nama} (${detail.jadwalAsal.shift.jamMulai.substring(0, 2)}–${detail.jadwalAsal.shift.jamSelesai.substring(0, 2)})',
                        style: ShiftMartTheme.bodySm(
                          color: ShiftMartColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jadwal Tujuan', style: ShiftMartTheme.labelSm()),
                      const SizedBox(height: 2),
                      Text(
                        '${namaTujuan.split(' ').first} · ${detail.jadwalTujuan.shift.nama} (${detail.jadwalTujuan.shift.jamMulai.substring(0, 2)}–${detail.jadwalTujuan.shift.jamSelesai.substring(0, 2)})',
                        style: ShiftMartTheme.bodySm(
                          color: ShiftMartColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (isPending) ...[
            const SizedBox(height: 12),
            if (detail.validasiTerbaru.valid)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: ShiftMartColors.success,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Keduanya memenuhi aturan istirahat ${BusinessRules.minRestHours} jam & maks ${BusinessRules.maxWorkDaysPerWeek} hari kerja.',
                      style: ShiftMartTheme.bodySm(
                        color: ShiftMartColors.success,
                      ),
                    ),
                  ),
                ],
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ShiftMartColors.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: ShiftMartColors.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        detail.validasiTerbaru.alasan ??
                            'Melanggar aturan jadwal.',
                        style: ShiftMartTheme.bodySm(
                          color: ShiftMartColors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: canApprove ? onApprove : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('Setujui Tukar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: onReject,
                    style: FilledButton.styleFrom(
                      backgroundColor: ShiftMartColors.errorContainer,
                      foregroundColor: ShiftMartColors.onErrorContainer,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
