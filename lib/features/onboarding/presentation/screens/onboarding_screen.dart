import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/app/router/app_routes.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/widgets/gisava_mark.dart';
import 'package:gisava/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Concise, single-screen introduction to GISAVA explaining the product in
/// plain language without tedious multi-page promotional carousels.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.login);
            }
          },
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(onboardingSeenProvider.notifier).markSeen();
              if (context.mounted) {
                context.go(AppRoutes.login);
              }
            },
            child: const Text('Skip'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      GisavaMark(size: 40),
                      SizedBox(width: 12),
                      Text(
                        'GISAVA',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'A calm place to set money aside.',
                    style: theme.textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'GISAVA helps you build savings step by step using a wallet '
                    'you control and an open savings contract on Base Sepolia.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(GisavaRadii.lg),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AccumulationMosaic(
                          fillFraction: 0.42,
                          height: 74,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'A little more, every day.',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Every deposit adds to your own balance on the '
                          'contract, separate from your spending wallet.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _PillarRow(
                    icon: Icons.spa_outlined,
                    title: 'Save at your own pace',
                    description: 'There are no minimum deposits, no lockups, and no penalties when you need your money back.',
                  ),
                  const SizedBox(height: 14),
                  const _PillarRow(
                    icon: Icons.shield_outlined,
                    title: 'Your savings belong to you',
                    description: 'Your embedded wallet is created when you sign in. Only your wallet can authorize deposits or withdrawals.',
                  ),
                  const SizedBox(height: 14),
                  const _PillarRow(
                    icon: Icons.layers_outlined,
                    title: 'Start with what you have',
                    description: 'Save native ETH or supported ERC-20 tokens on Base Sepolia. No interest or investment returns are promised.',
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: () async {
                      await ref
                          .read(onboardingSeenProvider.notifier)
                          .markSeen();
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    },
                    child: const Text('Continue to sign in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillarRow extends StatelessWidget {
  const _PillarRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.leafSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: colors.forest),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
