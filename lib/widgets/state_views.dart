import 'package:material_ui/material_ui.dart';

import '../constants/app_theme.dart';

/// Tampilan memuat (loading state) konsisten untuk semua layar data (PRD §7).
class ShiftMartLoadingView extends StatelessWidget {
  final String message;

  const ShiftMartLoadingView({
    super.key,
    this.message = 'Memuat data...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: ShiftMartColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: ShiftMartTheme.bodyMd(
                color: ShiftMartColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tampilan kosong (empty state) konsisten untuk semua layar data (PRD §7).
class ShiftMartEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  const ShiftMartEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ShiftMartColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftMartColors.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: ShiftMartColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 26, color: ShiftMartColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: ShiftMartTheme.titleMd(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: ShiftMartTheme.bodySm(color: ShiftMartColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
          if (secondaryActionLabel != null && onSecondaryAction != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onSecondaryAction,
              child: Text(
                secondaryActionLabel!,
                style: ShiftMartTheme.labelMd(color: ShiftMartColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tampilan galat (error state) konsisten dengan tombol coba lagi (PRD §7).
class ShiftMartErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ShiftMartErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ShiftMartColors.errorContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: ShiftMartColors.onErrorContainer,
              ),
              const SizedBox(height: 12),
              Text(
                'Terjadi Kesalahan',
                style: ShiftMartTheme.titleMd(
                  color: ShiftMartColors.onErrorContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: ShiftMartTheme.bodySm(
                  color: ShiftMartColors.onErrorContainer,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: ShiftMartColors.error,
                  foregroundColor: ShiftMartColors.onError,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
