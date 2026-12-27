import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../models/jadwal.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

/// Layar 5: Presensi (F4 — catat tanggal, jam masuk, jam keluar, shift lewat tengah malam).
class PresensiScreen extends StatefulWidget {
  const PresensiScreen({super.key});

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  late DateTime _selectedDate;
  int? _selectedJadwalId;
  TimeOfDay _jamMasuk = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _jamKeluar = const TimeOfDay(hour: 15, minute: 0);
  bool _belumPulang = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _changeDate(int deltaDays) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: deltaDays));
      _selectedJadwalId = null;
    });
  }

  void _syncTimesFromJadwal(
    JadwalDenganShift item,
    ShiftMartProvider provider,
  ) {
    final existing = item.jadwal.id != null
        ? provider.findPresensiByJadwalId(item.jadwal.id!)
        : null;

    if (existing != null) {
      _jamMasuk = TimeOfDay.fromDateTime(existing.waktuMasuk);
      if (existing.waktuKeluar != null) {
        _jamKeluar = TimeOfDay.fromDateTime(existing.waktuKeluar!);
        _belumPulang = false;
      } else {
        final endParts = item.shift.jamSelesai.split(':');
        _jamKeluar = TimeOfDay(
          hour: int.parse(endParts[0]),
          minute: int.parse(endParts[1]),
        );
        _belumPulang = false; // Memudahkan saat klik "Catat Pulang"
      }
      return;
    }

    final startParts = item.shift.jamMulai.split(':');
    final endParts = item.shift.jamSelesai.split(':');
    _jamMasuk = TimeOfDay(
      hour: int.parse(startParts[0]),
      minute: int.parse(startParts[1]),
    );
    _jamKeluar = TimeOfDay(
      hour: int.parse(endParts[0]),
      minute: int.parse(endParts[1]),
    );
    _belumPulang = false;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();

    return SafeArea(
      child: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, ShiftMartProvider provider) {
    if (provider.isLoading && provider.shiftList.isEmpty) {
      return const ShiftMartLoadingView(message: 'Memuat data presensi...');
    }

    if (provider.errorMessage != null) {
      return ShiftMartErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    final jadwalHari = provider.jadwalPadaTanggal(_selectedDate);
    final presensiHari = provider.daftarPresensiDetail(date: _selectedDate);

    // Pastikan jadwal terpilih valid untuk tanggal aktif
    JadwalDenganShift? selectedJadwal;
    if (jadwalHari.isNotEmpty) {
      final matches = jadwalHari.where((j) => j.jadwal.id == _selectedJadwalId);
      if (matches.isNotEmpty) {
        selectedJadwal = matches.first;
      } else {
        selectedJadwal = jadwalHari.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _selectedJadwalId = selectedJadwal!.jadwal.id;
            _syncTimesFromJadwal(selectedJadwal, provider);
          });
        });
      }
    }

    // Hitung pratinjau durasi & lembur
    final waktu = provider.calculator.susunWaktuPresensi(
      tanggalShift: _selectedDate,
      jamMasuk: _jamMasuk.hour,
      menitMasuk: _jamMasuk.minute,
      jamKeluar: _jamKeluar.hour,
      menitKeluar: _jamKeluar.minute,
    );
    final isTimeValid = _belumPulang || waktu.waktuKeluar.isAfter(waktu.waktuMasuk);
    final previewHasil = (!_belumPulang &&
            isTimeValid &&
            selectedJadwal?.karyawan != null)
        ? provider.calculator.hitungLembur(
            waktuMasuk: waktu.waktuMasuk,
            waktuKeluar: waktu.waktuKeluar,
            gajiBulanan: selectedJadwal!.karyawan!.gajiBulanan,
          )
        : null;

    return RefreshIndicator(
      onRefresh: provider.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _changeDate(-1),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 18,
                              color: ShiftMartColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setState(() {
                                _selectedDate = picked;
                                _selectedJadwalId = null;
                              });
                            }
                          },
                          child: Text(
                            Formatters.formatFullDate(_selectedDate),
                            style: ShiftMartTheme.labelMd(
                              color: ShiftMartColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () => _changeDate(1),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: ShiftMartColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Catat Presensi',
                      style: ShiftMartTheme.displayLgMobile(),
                    ),
                  ],
                ),
              ),
              ShiftMartBadge(
                label: '${presensiHari.length} / ${jadwalHari.length} tercatat',
                tone: ShiftMartBadgeTone.secondary,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Form Input Jam Kerja
          if (jadwalHari.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.event_busy_outlined,
              title: 'Tidak Ada Jadwal di Tanggal Ini',
              description:
                  'Belum ada karyawan yang dijadwalkan pada ${Formatters.formatFullDate(_selectedDate)}. Buat jadwal terlebih dahulu untuk mencatat presensi.',
              actionLabel: 'Buka Jadwal Mingguan',
              onAction: () => context.go('/jadwal'),
            )
          else
            Container(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Input Jam Kerja', style: ShiftMartTheme.titleLg()),
                      if (selectedJadwal != null)
                        ShiftMartBadge(
                          label: 'Shift ${selectedJadwal.shift.nama}',
                          tone: ShiftMartBadgeTone.info,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Pilih Jadwal Karyawan',
                    style: ShiftMartTheme.labelMd(),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    initialValue: selectedJadwal?.jadwal.id,
                    isExpanded: true,
                    items: jadwalHari
                        .map(
                          (item) => DropdownMenuItem<int>(
                            value: item.jadwal.id,
                            child: Text(
                              '${item.karyawan?.nama ?? '-'} — Shift ${item.shift.nama} (${item.shift.rangeLabel})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      final chosen =
                          jadwalHari.firstWhere((j) => j.jadwal.id == value);
                      setState(() {
                        _selectedJadwalId = value;
                        _syncTimesFromJadwal(chosen, provider);
                      });
                    },
                  ),
                  const SizedBox(height: 14),

                  // Jam Masuk & Jam Keluar
                  Row(
                    children: [
                      Expanded(
                        child: _TimePickerField(
                          label: 'Jam Masuk',
                          value: _formatTimeOfDay(_jamMasuk),
                          onTap: () => _pickTime(isMasuk: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TimePickerField(
                          label: 'Jam Keluar',
                          value: _belumPulang
                              ? 'Belum pulang'
                              : _formatTimeOfDay(_jamKeluar),
                          enabled: !_belumPulang,
                          onTap: () => _pickTime(isMasuk: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    value: _belumPulang,
                    onChanged: (v) => setState(() => _belumPulang = v ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    title: Text(
                      'Belum pulang (catat jam masuk saja)',
                      style: ShiftMartTheme.bodySm(
                        color: ShiftMartColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Pratinjau durasi otomatis / pesan validasi
                  if (!_belumPulang && !isTimeValid)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ShiftMartColors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Jam keluar harus setelah jam masuk (tidak boleh sama persis).',
                        style: ShiftMartTheme.bodySm(
                          color: ShiftMartColors.onErrorContainer,
                        ),
                      ),
                    )
                  else if (previewHasil != null)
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
                                Text(
                                  waktu.lewatTengahMalam
                                      ? 'Shift lewat tengah malam (+1 hari)'
                                      : 'Shift hari yang sama',
                                  style: ShiftMartTheme.bodySm(),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Durasi: ${Formatters.formatDurationFull(previewHasil.durasiKerja)}',
                                  style: ShiftMartTheme.titleMd(),
                                ),
                              ],
                            ),
                          ),
                          ShiftMartBadge(
                            label: previewHasil.adaLembur
                                ? 'Lembur ${Formatters.formatHoursDecimal(previewHasil.jamLembur)}'
                                : 'Lembur 0',
                            tone: previewHasil.adaLembur
                                ? ShiftMartBadgeTone.warning
                                : ShiftMartBadgeTone.success,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: (_saving || !isTimeValid || selectedJadwal == null)
                          ? null
                          : () => _handleSave(
                                provider,
                                selectedJadwal!,
                                waktu.waktuMasuk,
                                _belumPulang ? null : waktu.waktuKeluar,
                              ),
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ShiftMartColors.onPrimary,
                              ),
                            )
                          : const Text('Simpan Presensi'),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          // Daftar Presensi Hari Ini
          Text('Presensi Tanggal Ini', style: ShiftMartTheme.titleLg()),
          const SizedBox(height: 12),

          if (presensiHari.isEmpty)
            const ShiftMartEmptyView(
              icon: Icons.fact_check_outlined,
              title: 'Belum Ada Presensi Tercatat',
              description:
                  'Pilih jadwal karyawan di atas lalu tekan Simpan Presensi untuk mencatat kehadiran.',
            )
          else
            Column(
              children: [
                for (final item in presensiHari) ...[
                  _PresensiHistoryCard(
                    item: item,
                    onTapEdit: () {
                      final match = jadwalHari
                          .where((j) => j.jadwal.id == item.jadwal.id);
                      if (match.isNotEmpty) {
                        setState(() {
                          _selectedJadwalId = item.jadwal.id;
                          _syncTimesFromJadwal(match.first, provider);
                        });
                      }
                    },
                    onDelete: () async {
                      if (item.presensi.id == null) return;
                      final err =
                          await provider.hapusPresensi(item.presensi.id!);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ?? 'Catatan presensi ${item.karyawan.nama} dihapus.',
                            ),
                          ),
                        );
                      }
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

  Future<void> _pickTime({required bool isMasuk}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isMasuk ? _jamMasuk : _jamKeluar,
      builder: (ctx, child) {
        return MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isMasuk) {
          _jamMasuk = picked;
        } else {
          _jamKeluar = picked;
        }
      });
    }
  }

  Future<void> _handleSave(
    ShiftMartProvider provider,
    JadwalDenganShift jadwal,
    DateTime waktuMasuk,
    DateTime? waktuKeluar,
  ) async {
    setState(() => _saving = true);
    final err = await provider.simpanPresensi(
      jadwalId: jadwal.jadwal.id!,
      waktuMasuk: waktuMasuk,
      waktuKeluar: waktuKeluar,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'Presensi ${jadwal.karyawan?.nama ?? ''} berhasil disimpan.',
        ),
      ),
    );
  }

  static String _formatTimeOfDay(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _TimePickerField extends StatelessWidget {
  final String label;
  final String value;
  final bool enabled;
  final VoidCallback onTap;

  const _TimePickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ShiftMartTheme.labelMd()),
        const SizedBox(height: 6),
        InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: enabled
                  ? ShiftMartColors.surfaceContainerLowest
                  : ShiftMartColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ShiftMartColors.outlineVariant),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: ShiftMartTheme.monoMd(
                    color: enabled
                        ? ShiftMartColors.onSurface
                        : ShiftMartColors.onSurfaceVariant,
                  ),
                ),
                Icon(
                  Icons.access_time_rounded,
                  size: 18,
                  color: enabled
                      ? ShiftMartColors.primary
                      : ShiftMartColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PresensiHistoryCard extends StatelessWidget {
  final PresensiDetail item;
  final VoidCallback onTapEdit;
  final VoidCallback onDelete;

  const _PresensiHistoryCard({
    required this.item,
    required this.onTapEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final hasil = item.hasilLembur;
    final masukText = Formatters.formatTimeHHmm(item.presensi.waktuMasuk);
    final keluarText = item.presensi.waktuKeluar != null
        ? Formatters.formatTimeHHmm(item.presensi.waktuKeluar!)
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.karyawan.nama, style: ShiftMartTheme.titleMd()),
                const SizedBox(height: 3),
                Text(
                  keluarText != null
                      ? 'Shift ${item.shift.nama} · $masukText – $keluarText'
                      : 'Shift ${item.shift.nama} · Masuk $masukText',
                  style: ShiftMartTheme.bodySm(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (hasil == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const ShiftMartBadge(
                  label: 'Sedang Kerja',
                  tone: ShiftMartBadgeTone.info,
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: onTapEdit,
                  child: Text(
                    'Catat Pulang',
                    style: ShiftMartTheme.labelSm(color: ShiftMartColors.primary)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShiftMartBadge(
                  label: Formatters.formatHoursDecimal(hasil.jamKerja),
                  tone: hasil.adaLembur
                      ? ShiftMartBadgeTone.warning
                      : ShiftMartBadgeTone.success,
                ),
                const SizedBox(height: 4),
                Text(
                  hasil.adaLembur
                      ? 'Lembur ${Formatters.formatHoursDecimal(hasil.jamLembur)}'
                      : 'Lembur 0',
                  style: ShiftMartTheme.labelSm(
                    color: hasil.adaLembur
                        ? ShiftMartColors.primary
                        : ShiftMartColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 18,
              color: ShiftMartColors.onSurfaceVariant,
            ),
            onSelected: (value) {
              if (value == 'edit') onTapEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Ubah jam')),
              PopupMenuItem(value: 'delete', child: Text('Hapus presensi')),
            ],
          ),
        ],
      ),
    );
  }
}
