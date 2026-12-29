import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/app/router/app_routes.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/theme/theme_controller.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/auth/presentation/controllers/auth_account_provider.dart';
import 'package:gisava/features/auth/presentation/controllers/auth_controller.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authAccountSummaryProvider);
    final walletAsync = ref.watch(walletControllerProvider);
    final appearance = ref.watch(appAppearanceProvider);
    final config = ref.watch(blockchainConfigProvider);
    final previewScenario = ref.watch(devPreviewScenarioProvider);
    final authLoading = ref.watch(authControllerProvider).isLoading;

    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          children: [
            _SectionHeader(title: 'Account & wallet'),
            const SizedBox(height: 10),
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.leafSoft,
                      foregroundColor: colors.forest,
                      child: const Icon(Icons.person_outline_rounded),
                    ),
                    title: Text(
                      account?.email ?? account?.displayName ?? 'Signed in',
                      style: theme.textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Signed in via ${account?.authMethodLabel ?? 'Privy'}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: colors.forest,
                    ),
                    title: const Text('Embedded wallet'),
                    subtitle: Text(
                      walletAsync.when(
                        data: (w) => TokenAmount.shortenHex(w.address),
                        loading: () => 'Loading wallet...',
                        error: (_, _) => 'Tap to view wallet status',
                      ),
                      style: GisavaTypography.monoStyle(
                        context,
                        fontSize: 12.5,
                        color: colors.inkMuted,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.wallet),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: 'Preferences'),
            const SizedBox(height: 10),
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Appearance', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 10),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {appearance.themeMode},
                          onSelectionChanged: (modes) {
                            ref
                                .read(appAppearanceProvider.notifier)
                                .setThemeMode(modes.first);
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Hide balances'),
                    subtitle: const Text(
                      'Mask amounts on Home, Savings, and Activity screens.',
                    ),
                    value: appearance.hideBalances,
                    onChanged: (_) => ref
                        .read(appAppearanceProvider.notifier)
                        .toggleHideBalances(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Reduce motion'),
                    subtitle: const Text(
                      'Minimize transitions and balance reveal animations.',
                    ),
                    value: appearance.reduceMotion,
                    onChanged: (value) => ref
                        .read(appAppearanceProvider.notifier)
                        .setReduceMotion(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: 'Network & contract'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Active network', style: theme.textTheme.bodySmall),
                      StatusBadge(
                        label: '${config.networkName} (${config.chainId})',
                        tone: StatusTone.neutral,
                        icon: Icons.hub_outlined,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Savings contract',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        config.hasContractAddress
                            ? TokenAmount.shortenHex(
                                config.gisavaContractAddressHex!,
                              )
                            : 'Not configured',
                        style: GisavaTypography.monoStyle(
                          context,
                          fontSize: 12.5,
                          color: config.hasContractAddress
                              ? colors.ink
                              : colors.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Development build on Base Sepolia testnet. Real mainnet '
                    'transactions are disabled. GISAVA is experimental and '
                    'has not undergone an external security audit.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: 'Development preview'),
            const SizedBox(height: 4),
            Text(
              'Explore simulated states for UI testing without affecting real balances.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < PreviewScenario.values.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _ScenarioTile(
                      scenario: PreviewScenario.values[i],
                      selected: previewScenario == PreviewScenario.values[i],
                      onTap: () => ref
                          .read(devPreviewScenarioProvider.notifier)
                          .setScenario(PreviewScenario.values[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: 'Support & about'),
            const SizedBox(height: 10),
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.help_outline_rounded,
                      color: colors.forest,
                    ),
                    title: const Text('Help & explanations'),
                    subtitle: const Text(
                      'How savings, approvals, and fees work',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.help),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.info_outline_rounded,
                      color: colors.forest,
                    ),
                    title: const Text('About GISAVA'),
                    subtitle: const Text('Version 1.0.0 (Base Sepolia V1)'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.onboarding),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: authLoading
                  ? null
                  : () => _confirmLogout(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error.withValues(alpha: 0.45)),
              ),
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: Text(authLoading ? 'Signing out...' : 'Sign out'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign out of GISAVA?'),
          content: const Text(
            'Your embedded wallet remains tied to your Google account when you sign back in.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (shouldSignOut == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _ScenarioTile extends StatelessWidget {
  const _ScenarioTile({
    required this.scenario,
    required this.selected,
    required this.onTap,
  });

  final PreviewScenario scenario;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    return ListTile(
      title: Text(
        scenario.label,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      trailing: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_off_rounded,
        color: selected ? colors.forest : colors.inkMuted,
      ),
      onTap: onTap,
    );
  }
}
