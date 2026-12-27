import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../models/jadwal.dart';
import '../models/shift.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

/// Layar 1: Beranda — Jadwal hari ini, ringkasan toko, dan menu utama.
class BerandaScreen extends StatelessWidget {
  const BerandaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = Formatters.mondayOfWeek(today);
    final sunday = monday.add(const Duration(days: 6));

    return SafeArea(
      child: _buildBody(context, provider, now, today, monday, sunday),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ShiftMartProvider provider,
    DateTime now,
    DateTime today,
    DateTime monday,
    DateTime sunday,
  ) {
    if (provider.isLoading && provider.shiftList.isEmpty) {
      return const ShiftMartLoadingView(message: 'Memuat ringkasan toko...');
    }

    if (provider.errorMessage != null) {
      return ShiftMartErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    final jadwalHariIni = provider.jadwalPadaTanggal(today);
    final totalLemburMingguIni = provider.totalJamLemburPeriode(monday, sunday);
    final pendingSwap = provider.jumlahTukarShiftMenunggu;

    // Tentukan shift yang sedang berlangsung berdasarkan jam saat ini
    final activeShift = _determineActiveShift(provider.shiftList, now);
    final activeShiftSchedules = activeShift == null
        ? <JadwalDenganShift>[]
        : jadwalHariIni.where((j) => j.shift.id == activeShift.id).toList();

    final tercatatMasuk = activeShiftSchedules
        .where(
          (j) =>
              j.jadwal.id != null &&
              provider.findPresensiByJadwalId(j.jadwal.id!) != null,
        )
        .length;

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
                    Formatters.formatFullDate(today),
                    style: ShiftMartTheme.labelMd(
                      color: ShiftMartColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Halo, Admin!', style: ShiftMartTheme.displayLgMobile()),
                ],
              ),
              CircleIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifikasi pengajuan tukar shift',
                badgeCount: pendingSwap,
                onPressed: () => context.push('/tukar-shift'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Banner cepat muat data contoh jika database masih kosong
          if (provider.karyawanList.isEmpty) ...[
            ShiftMartEmptyView(
              icon: Icons.storefront_rounded,
              title: 'Selamat Datang di ShiftMart',
              description: 'Belum ada data karyawan. Tambah karyawan pertama atau muat data contoh untuk langsung melihat simulasi jadwal, presensi, dan lembur.',
              actionLabel: 'Muat Data Contoh',
              onAction: () async {
                await provider.muatDataContoh();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data contoh berhasil dimuat.'),
                    ),
                  );
                }
              },
              secondaryActionLabel: 'Tambah Karyawan Manual',
              onSecondaryAction: () => context.push('/karyawan/tambah'),
            ),
            const SizedBox(height: 20),
          ] else ...[
            // Active Shift Highlight Card
            _ActiveShiftCard(
              activeShift: activeShift,
              schedules: activeShiftSchedules,
              tercatatMasuk: tercatatMasuk,
              onCatatPresensi: () => context.go('/presensi'),
            ),
            const SizedBox(height: 20),
          ],

          // Quick Summary Metrics (2x2 kompak sesuai isi teks)
          Text('Ringkasan Toko', style: ShiftMartTheme.titleLg()),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Karyawan',
                    value: '${provider.karyawanList.length}',
                    subtitle: 'Terdaftar di toko',
                    icon: Icons.group_outlined,
                    iconBg: ShiftMartColors.secondaryContainer,
                    iconFg: ShiftMartColors.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    label: 'Shift Hari Ini',
                    value: '${jadwalHariIni.length}',
                    subtitle: '${provider.shiftList.length} master shift',
                    icon: Icons.calendar_today_outlined,
                    iconBg: ShiftMartColors.infoContainer,
                    iconFg: ShiftMartColors.onInfoContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Total Lembur',
                    value: Formatters.formatHoursDecimal(totalLemburMingguIni),
                    subtitle: 'Periode minggu ini',
                    icon: Icons.more_time_rounded,
                    iconBg: ShiftMartColors.successContainer,
                    iconFg: ShiftMartColors.onSuccessContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    label: 'Tukar Shift',
                    value: '$pendingSwap',
                    subtitle: 'Menunggu persetujuan',
                    icon: Icons.swap_horiz_rounded,
                    iconBg: ShiftMartColors.warningContainer,
                    iconFg: ShiftMartColors.onWarningContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Menu Utama (2x2 kompak sesuai isi teks)
          Text('Menu Utama', style: ShiftMartTheme.titleLg()),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MenuCard(
                    title: 'Jadwal Mingguan',
                    subtitle: 'Atur Senin–Minggu',
                    icon: Icons.calendar_month_outlined,
                    iconBg: ShiftMartColors.secondaryContainer,
                    iconFg: ShiftMartColors.onSecondaryContainer,
                    onTap: () => context.go('/jadwal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MenuCard(
                    title: 'Data Karyawan',
                    subtitle: 'Profil & gaji bulanan',
                    icon: Icons.badge_outlined,
                    iconBg: ShiftMartColors.infoContainer,
                    iconFg: ShiftMartColors.onInfoContainer,
                    onTap: () => context.push('/karyawan'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MenuCard(
                    title: 'Catat Presensi',
                    subtitle: 'Jam masuk & keluar',
                    icon: Icons.fact_check_outlined,
                    iconBg: ShiftMartColors.successContainer,
                    iconFg: ShiftMartColors.onSuccessContainer,
                    onTap: () => context.go('/presensi'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MenuCard(
                    title: 'Tukar Shift',
                    subtitle: 'Persetujuan atasan',
                    icon: Icons.swap_horiz_rounded,
                    iconBg: ShiftMartColors.warningContainer,
                    iconFg: ShiftMartColors.onWarningContainer,
                    badgeText: pendingSwap > 0 ? '$pendingSwap baru' : null,
                    onTap: () => context.push('/tukar-shift'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Jadwal Hari Ini
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Jadwal Hari Ini', style: ShiftMartTheme.titleLg()),
              TextButton(
                onPressed: () => context.go('/jadwal'),
                child: Text(
                  'Lihat Semua',
                  style: ShiftMartTheme.labelMd(color: ShiftMartColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (provider.shiftList.isEmpty)
            const ShiftMartEmptyView(
              icon: Icons.schedule_rounded,
              title: 'Master shift belum tersedia',
              description: 'Muat ulang aplikasi untuk mengisi master shift.',
            )
          else
            Column(
              children: [
                for (final shift in provider.shiftList) ...[
                  _TodayShiftCard(
                    shift: shift,
                    schedules: jadwalHariIni
                        .where((j) => j.shift.id == shift.id)
                        .toList(),
                    status: _shiftStatusForNow(shift, now),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Shift? _determineActiveShift(List<Shift> shifts, DateTime now) {
    if (shifts.isEmpty) return null;
    final h = now.hour;
    if (h >= 7 && h < 15) {
      return shifts.firstWhere((s) => s.id == 1, orElse: () => shifts.first);
    } else if (h >= 15 && h < 23) {
      return shifts.firstWhere((s) => s.id == 2, orElse: () => shifts.first);
    } else {
      return shifts.firstWhere((s) => s.id == 3, orElse: () => shifts.last);
    }
  }

  (String, ShiftMartBadgeTone) _shiftStatusForNow(Shift shift, DateTime now) {
    final h = now.hour;
    if (shift.id == 1) {
      if (h < 7) return ('Terjadwal', ShiftMartBadgeTone.neutral);
      if (h < 15) return ('Berjalan', ShiftMartBadgeTone.info);
      return ('Selesai', ShiftMartBadgeTone.success);
    }
    if (shift.id == 2) {
      if (h < 15) return ('Terjadwal', ShiftMartBadgeTone.neutral);
      if (h < 23) return ('Berjalan', ShiftMartBadgeTone.info);
      return ('Selesai', ShiftMartBadgeTone.success);
    }
    if (h >= 23 || h < 7) return ('Berjalan', ShiftMartBadgeTone.info);
    return ('Terjadwal', ShiftMartBadgeTone.neutral);
  }
}

class _ActiveShiftCard extends StatelessWidget {
  final Shift? activeShift;
  final List<JadwalDenganShift> schedules;
  final int tercatatMasuk;
  final VoidCallback onCatatPresensi;

  const _ActiveShiftCard({
    required this.activeShift,
    required this.schedules,
    required this.tercatatMasuk,
    required this.onCatatPresensi,
  });

  @override
  Widget build(BuildContext context) {
    final total = schedules.length;
    final progress = total == 0 ? 0.0 : (tercatatMasuk / total).clamp(0.0, 1.0);
    final names = schedules.isEmpty
        ? 'Belum ada karyawan dijadwalkan'
        : schedules.map((s) => s.karyawan?.nama ?? '-').join(', ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShiftMartColors.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
                      'Shift Berjalan Sekarang',
                      style: ShiftMartTheme.labelMd(
                        color: ShiftMartColors.onPrimaryContainer.withValues(
                          alpha: 0.9,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeShift != null
                          ? 'Shift ${activeShift!.nama}'
                          : 'Shift Toko',
                      style: ShiftMartTheme.headlineMd(
                        color: ShiftMartColors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeShift != null
                          ? '${activeShift!.rangeLabel} WIB'
                          : '-',
                      style: ShiftMartTheme.monoMd(
                        color: ShiftMartColors.onPrimaryContainer.withValues(
                          alpha: 0.95,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ShiftMartColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: ShiftMartColors.onPrimary,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Presensi masuk tercatat',
                style: ShiftMartTheme.bodySm(
                  color: ShiftMartColors.onPrimaryContainer.withValues(
                    alpha: 0.9,
                  ),
                ),
              ),
              Text(
                '$tercatatMasuk / $total karyawan',
                style: ShiftMartTheme.labelMd(
                  color: ShiftMartColors.onPrimaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: ShiftMartColors.primary,
              valueColor: const AlwaysStoppedAnimation<Color>(
                ShiftMartColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ShiftMartTheme.bodySm(
                    color: ShiftMartColors.onPrimaryContainer.withValues(
                      alpha: 0.9,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: onCatatPresensi,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ShiftMartColors.surfaceContainerLowest,
                  foregroundColor: ShiftMartColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Catat Presensi',
                  style: ShiftMartTheme.labelMd(color: ShiftMartColors.primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: ShiftMartTheme.labelMd(
                    color: ShiftMartColors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconFg),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: ShiftMartTheme.headlineMd().copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: ShiftMartTheme.bodySm(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String? badgeText;
  final VoidCallback onTap;

  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.onTap,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ShiftMartColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ShiftMartColors.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: iconFg),
                  ),
                  if (badgeText != null)
                    ShiftMartBadge(
                      label: badgeText!,
                      tone: ShiftMartBadgeTone.warning,
                    )
                  else
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ShiftMartColors.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(title, style: ShiftMartTheme.titleMd()),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: ShiftMartTheme.bodySm(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayShiftCard extends StatelessWidget {
  final Shift shift;
  final List<JadwalDenganShift> schedules;
  final (String, ShiftMartBadgeTone) status;

  const _TodayShiftCard({
    required this.shift,
    required this.schedules,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final style = ShiftVisualStyle.forShiftName(shift.nama);
    final employeesText = schedules.isEmpty
        ? 'Belum ada karyawan terjadwal'
        : schedules.map((e) => e.karyawan?.nama ?? '-').join(', ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: style.containerColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(style.icon, size: 19, color: style.onContainerColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      'Shift ${shift.nama}',
                      style: ShiftMartTheme.titleMd(),
                    ),
                    Text(
                      shift.rangeLabel,
                      style: ShiftMartTheme.monoMd(
                        color: ShiftMartColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  employeesText,
                  style: ShiftMartTheme.bodySm(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ShiftMartBadge(label: status.$1, tone: status.$2),
        ],
      ),
    );
  }
}
