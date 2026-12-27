import 'package:material_ui/material_ui.dart';

import '../constants/app_theme.dart';

/// Varian lencana semantik ShiftMart.
enum ShiftMartBadgeTone {
  success,
  warning,
  info,
  error,
  secondary,
  neutral,
}

/// Lencana status pil penuh (`rounded-full`) sesuai `shiftmart_design_system.md`.
class ShiftMartBadge extends StatelessWidget {
  final String label;
  final ShiftMartBadgeTone tone;

  const ShiftMartBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      ShiftMartBadgeTone.success => (
          ShiftMartColors.successContainer,
          ShiftMartColors.onSuccessContainer,
        ),
      ShiftMartBadgeTone.warning => (
          ShiftMartColors.warningContainer,
          ShiftMartColors.onWarningContainer,
        ),
      ShiftMartBadgeTone.info => (
          ShiftMartColors.infoContainer,
          ShiftMartColors.onInfoContainer,
        ),
      ShiftMartBadgeTone.error => (
          ShiftMartColors.errorContainer,
          ShiftMartColors.onErrorContainer,
        ),
      ShiftMartBadgeTone.secondary => (
          ShiftMartColors.secondaryContainer,
          ShiftMartColors.onSecondaryContainer,
        ),
      ShiftMartBadgeTone.neutral => (
          ShiftMartColors.surfaceContainerHigh,
          ShiftMartColors.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: ShiftMartTheme.labelSm(color: fg).copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Helper gaya visual berdasarkan nama shift (`Pagi`, `Siang`, `Malam`).
class ShiftVisualStyle {
  final Color containerColor;
  final Color onContainerColor;
  final Color dotColor;
  final IconData icon;

  const ShiftVisualStyle({
    required this.containerColor,
    required this.onContainerColor,
    required this.dotColor,
    required this.icon,
  });

  static ShiftVisualStyle forShiftName(String namaShift) {
    switch (namaShift.toLowerCase()) {
      case 'pagi':
        return const ShiftVisualStyle(
          containerColor: ShiftMartColors.infoContainer,
          onContainerColor: ShiftMartColors.onInfoContainer,
          dotColor: ShiftMartColors.info,
          icon: Icons.wb_sunny_outlined,
        );
      case 'siang':
        return const ShiftVisualStyle(
          containerColor: ShiftMartColors.warningContainer,
          onContainerColor: ShiftMartColors.onWarningContainer,
          dotColor: ShiftMartColors.warning,
          icon: Icons.wb_twilight_rounded,
        );
      case 'malam':
      default:
        return const ShiftVisualStyle(
          containerColor: ShiftMartColors.secondaryContainer,
          onContainerColor: ShiftMartColors.onSecondaryContainer,
          dotColor: ShiftMartColors.primary,
          icon: Icons.dark_mode_outlined,
        );
    }
  }
}

/// Tombol ikon bulat bergaya ShiftMart (untuk header kembali, tambah, notifikasi).
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int? badgeCount;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: ShiftMartColors.surfaceContainerLowest,
          shape: const CircleBorder(
            side: BorderSide(color: ShiftMartColors.outlineVariant),
          ),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Tooltip(
              message: tooltip,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  icon,
                  size: 20,
                  color: ShiftMartColors.onSurface,
                ),
              ),
            ),
          ),
        ),
        if (badgeCount != null && badgeCount! > 0)
          Positioned(
            top: -3,
            right: -3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: ShiftMartColors.error,
                borderRadius: BorderRadius.circular(9999),
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                style: ShiftMartTheme.labelSm(color: ShiftMartColors.onError)
                    .copyWith(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }
}
