import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Explicit indicator displayed whenever Development Preview fixtures are active.
/// Simulated balances and transactions are never presented as live on-chain data.
class PreviewBanner extends StatelessWidget {
  const PreviewBanner({super.key, required this.scenarioLabel, this.onExit});

  final String scenarioLabel;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    return Semantics(
      label: 'Development preview active: $scenarioLabel',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.ochreSoft,
          borderRadius: BorderRadius.circular(GisavaRadii.md),
          border: Border.all(color: colors.ochre.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Icon(Icons.science_outlined, size: 18, color: colors.ochre),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Development preview ($scenarioLabel). Simulated data only.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.ink, fontWeight: FontWeight.w600),
              ),
            ),
            if (onExit != null)
              TextButton(
                onPressed: onExit,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Use live'),
              ),
          ],
        ),
      ),
    );
  }
}
