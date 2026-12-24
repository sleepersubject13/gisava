import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:material_ui/material_ui.dart';

enum StatusTone { success, pending, warning, error, neutral }

/// Status indicator pairing an icon with a short text label and tinted surface
/// so status is never communicated by color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final (fg, bg, defaultIcon) = switch (tone) {
      StatusTone.success => (
        colors.success,
        colors.successSoft,
        Icons.check_circle_outline_rounded,
      ),
      StatusTone.pending => (
        colors.pending,
        colors.pendingSoft,
        Icons.schedule_rounded,
      ),
      StatusTone.warning => (
        colors.warning,
        colors.warningSoft,
        Icons.info_outline_rounded,
      ),
      StatusTone.error => (
        colors.error,
        colors.errorSoft,
        Icons.error_outline_rounded,
      ),
      StatusTone.neutral => (
        colors.inkMuted,
        colors.surfaceMuted,
        Icons.circle_outlined,
      ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon ?? defaultIcon, size: compact ? 14 : 15, color: fg),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: fg, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
