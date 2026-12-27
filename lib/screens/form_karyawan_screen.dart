import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_theme.dart';
import '../constants/business_rules.dart';
import '../providers/shiftmart_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shift_badge.dart';

/// Layar 3: Form Karyawan — Tambah dan Ubah data karyawan (F1).
class FormKaryawanScreen extends StatefulWidget {
  final int? karyawanId;

  const FormKaryawanScreen({super.key, this.karyawanId});

  bool get isEditMode => karyawanId != null;

  @override
  State<FormKaryawanScreen> createState() => _FormKaryawanScreenState();
}

class _FormKaryawanScreenState extends State<FormKaryawanScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _gajiController;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ShiftMartProvider>();
    final existing = widget.karyawanId != null
        ? provider.findKaryawanById(widget.karyawanId!)
        : null;

    _namaController = TextEditingController(text: existing?.nama ?? '');
    _gajiController = TextEditingController(
      text: existing != null ? '${existing.gajiBulanan}' : '',
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _gajiController.dispose();
    super.dispose();
  }

  int get _parsedGaji => int.tryParse(_gajiController.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ShiftMartProvider>();
    final estimasiUpahJam = _parsedGaji > 0
        ? provider.calculator.hitungUpahPerJam(_parsedGaji)
        : 0.0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            // Header
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Kembali ke Daftar Karyawan',
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isEditMode
                            ? 'Ubah Karyawan'
                            : 'Tambah Karyawan',
                        style: ShiftMartTheme.headlineLg(),
                      ),
                      Text(
                        'Data dasar untuk penjadwalan & lembur',
                        style: ShiftMartTheme.bodySm(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Form Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ShiftMartColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ShiftMartColors.outlineVariant),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nama Lengkap Karyawan',
                      style: ShiftMartTheme.labelMd(),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _namaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Siti Rahmawati',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama karyawan wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Wajib diisi dan ditampilkan pada tabel jadwal',
                      style: ShiftMartTheme.bodySm(),
                    ),
                    const SizedBox(height: 18),

                    Text(
                      'Gaji Bulanan (Rupiah)',
                      style: ShiftMartTheme.labelMd(),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _gajiController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: ShiftMartTheme.monoMd(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: '3460000',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 8),
                          child: Text(
                            'Rp',
                            style: ShiftMartTheme.monoMd(
                              color: ShiftMartColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 0, minHeight: 0),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Gaji bulanan harus lebih besar dari 0.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Harus lebih besar dari 0 untuk menghitung tarif lembur',
                      style: ShiftMartTheme.bodySm(),
                    ),
                    const SizedBox(height: 18),

                    // Pratinjau Tarif Lembur Real-time (PRD R4)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ShiftMartColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Estimasi Upah per Jam (÷ ${BusinessRules.hourlyWageDivisor})',
                                style: ShiftMartTheme.labelMd(
                                  color: ShiftMartColors.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                Formatters.formatRupiah(estimasiUpahJam),
                                style: ShiftMartTheme.monoMd(
                                  color: ShiftMartColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Perubahan gaji tidak mengubah upah lembur pada presensi yang sudah tercatat sebelumnya.',
                            style: ShiftMartTheme.bodySm(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Tombol Simpan & Batal
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitting ? null : _handleSubmit,
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ShiftMartColors.onPrimary,
                                ),
                              )
                            : Text(
                                widget.isEditMode
                                    ? 'Simpan Perubahan'
                                    : 'Simpan Karyawan',
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: ShiftMartColors.secondaryContainer,
                          foregroundColor: ShiftMartColors.onSecondaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _submitting ? null : () => context.pop(),
                        child: Text(
                          'Batalkan',
                          style: ShiftMartTheme.labelLg(
                            color: ShiftMartColors.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final provider = context.read<ShiftMartProvider>();
    final nama = _namaController.text.trim();
    final gaji = int.parse(_gajiController.text.trim());

    final String? error;
    if (widget.isEditMode) {
      error = await provider.ubahKaryawan(
        id: widget.karyawanId!,
        nama: nama,
        gajiBulanan: gaji,
      );
    } else {
      error = await provider.tambahKaryawan(nama: nama, gajiBulanan: gaji);
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEditMode
              ? 'Data $nama berhasil diperbarui.'
              : 'Karyawan $nama berhasil ditambahkan.',
        ),
      ),
    );
    context.pop();
  }
}
