import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../constants/business_rules.dart';
import '../models/karyawan.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';
import '../widgets/state_views.dart';

/// Layar 2: Daftar Karyawan (F1 — lihat, cari, tambah, ubah, hapus dengan konfirmasi).
class DaftarKaryawanScreen extends StatefulWidget {
  const DaftarKaryawanScreen({super.key});

  @override
  State<DaftarKaryawanScreen> createState() => _DaftarKaryawanScreenState();
}

class _DaftarKaryawanScreenState extends State<DaftarKaryawanScreen> {
  String _searchQuery = '';

  static const _avatarPalettes = [
    (ShiftMartColors.secondaryContainer, ShiftMartColors.onSecondaryContainer),
    (ShiftMartColors.infoContainer, ShiftMartColors.onInfoContainer),
    (ShiftMartColors.successContainer, ShiftMartColors.onSuccessContainer),
    (ShiftMartColors.warningContainer, ShiftMartColors.onWarningContainer),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftMartProvider>();
    final allKaryawan = provider.karyawanList;
    final filtered = _searchQuery.trim().isEmpty
        ? allKaryawan
        : allKaryawan
            .where((k) =>
                k.nama.toLowerCase().contains(_searchQuery.trim().toLowerCase()))
            .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header kontekstual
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
                        Text(
                          'Daftar Karyawan',
                          style: ShiftMartTheme.headlineLg(),
                        ),
                        Text(
                          '${allKaryawan.length} karyawan terdaftar',
                          style: ShiftMartTheme.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Tambah karyawan baru',
                    onPressed: () => context.push('/karyawan/tambah'),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _buildContent(context, provider, allKaryawan, filtered),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ShiftMartProvider provider,
    List<Karyawan> allKaryawan,
    List<Karyawan> filtered,
  ) {
    if (provider.isLoading && allKaryawan.isEmpty) {
      return const ShiftMartLoadingView(message: 'Memuat daftar karyawan...');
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
          // Pencarian
          TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: const InputDecoration(
              hintText: 'Cari nama karyawan...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: ShiftMartColors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Karyawan Aktif', style: ShiftMartTheme.titleLg()),
              Text(
                'Tarif lembur ÷ ${BusinessRules.hourlyWageDivisor}',
                style: ShiftMartTheme.bodySm(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (allKaryawan.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.badge_outlined,
              title: 'Belum Ada Karyawan',
              description:
                  'Tambahkan data karyawan beserta gaji bulanannya untuk mulai menyusun jadwal dan menghitung upah lembur.',
              actionLabel: 'Tambah Karyawan',
              onAction: () => context.push('/karyawan/tambah'),
            )
          else if (filtered.isEmpty)
            ShiftMartEmptyView(
              icon: Icons.search_off_rounded,
              title: 'Karyawan Tidak Ditemukan',
              description:
                  'Tidak ada nama karyawan yang cocok dengan "$_searchQuery".',
            )
          else
            Column(
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  _KaryawanCard(
                    karyawan: filtered[i],
                    palette: _avatarPalettes[i % _avatarPalettes.length],
                    upahPerJam: provider.calculator
                        .hitungUpahPerJam(filtered[i].gajiBulanan),
                    onEdit: () =>
                        context.push('/karyawan/edit/${filtered[i].id}'),
                    onDelete: () =>
                        _confirmDelete(context, provider, filtered[i]),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ShiftMartProvider provider,
    Karyawan karyawan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Hapus Karyawan?', style: ShiftMartTheme.titleLg()),
        content: Text(
          'Menghapus ${karyawan.nama} juga akan menghapus seluruh jadwal shift, presensi, dan pengajuan tukar shift terkait. Tindakan ini tidak dapat dibatalkan.',
          style: ShiftMartTheme.bodyMd(color: ShiftMartColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ShiftMartColors.error,
              foregroundColor: ShiftMartColors.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && karyawan.id != null) {
      final err = await provider.hapusKaryawan(karyawan.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err ?? '${karyawan.nama} berhasil dihapus.'),
          ),
        );
      }
    }
  }
}

class _KaryawanCard extends StatelessWidget {
  final Karyawan karyawan;
  final (Color, Color) palette;
  final double upahPerJam;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _KaryawanCard({
    required this.karyawan,
    required this.palette,
    required this.upahPerJam,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(karyawan.nama, style: ShiftMartTheme.titleMd()),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.formatRupiah(karyawan.gajiBulanan)} / bln',
                  style: ShiftMartTheme.monoMd(
                    color: ShiftMartColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.formatRupiah(upahPerJam)} / jam',
                  style: ShiftMartTheme.bodySm(color: ShiftMartColors.primary)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: ShiftMartColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: ShiftMartColors.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: ShiftMartColors.errorContainer,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: ShiftMartColors.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
