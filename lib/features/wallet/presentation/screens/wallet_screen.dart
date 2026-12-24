import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/widgets/info_sheet.dart';
import 'package:gisava/core/widgets/preview_banner.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(savingsOverviewProvider);
    final config = ref.watch(blockchainConfigProvider);
    final previewScenario = ref.watch(devPreviewScenarioProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Embedded Wallet'),
        actions: [
          IconButton(
            onPressed: () {
              showGisavaInfoSheet(
                context,
                title: 'About your wallet',
                summary:
                    'This is your non-custodial embedded wallet created when '
                    'you signed in. Funds here are ready to use, while funds '
                    'deposited into GISAVA sit in the savings smart contract.',
                points: const [
                  'Keep a small amount of Base Sepolia ETH in your wallet to pay network fees.',
                  'Only send assets on Base Sepolia. Sending from another network may make funds hard to recover.',
                  'Private keys stay protected inside Privy and are never displayed or stored in plain preferences.',
                ],
              );
            },
            tooltip: 'How this wallet works',
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            onPressed: () =>
                ref.read(savingsOverviewProvider.notifier).refresh(),
            tooltip: 'Refresh balances',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: overviewAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded, size: 44, color: colors.error),
                  const SizedBox(height: 16),
                  Text(
                    'We could not load your wallet details.',
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () =>
                        ref.read(savingsOverviewProvider.notifier).refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (overview) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(savingsOverviewProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  if (previewScenario != PreviewScenario.off) ...[
                    PreviewBanner(
                      scenarioLabel: previewScenario.label,
                      onExit: () => ref
                          .read(devPreviewScenarioProvider.notifier)
                          .setScenario(PreviewScenario.off),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(GisavaRadii.lg),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Receive assets',
                              style: theme.textTheme.titleMedium,
                            ),
                            StatusBadge(
                              label: overview.networkName,
                              tone: StatusTone.neutral,
                              icon: Icons.hub_outlined,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(GisavaRadii.md),
                            border: Border.all(color: colors.border),
                          ),
                          child: Semantics(
                            label:
                                'QR code for wallet address ${overview.walletAddress}',
                            child: QrImageView(
                              data: overview.walletAddress,
                              size: 176,
                              backgroundColor: Colors.white,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: Color(0xFF183C32),
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: Color(0xFF1A241F),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          overview.walletAddress,
                          textAlign: TextAlign.center,
                          style: GisavaTypography.monoStyle(
                            context,
                            fontSize: 12.5,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _copyAddress(
                                  context,
                                  overview.walletAddress,
                                ),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: const Text('Copy address'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: () => _openExplorer(
                                context,
                                config.addressUrl(overview.walletAddress),
                              ),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                              ),
                              label: const Text('Explorer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.warningSoft,
                      borderRadius: BorderRadius.circular(GisavaRadii.md),
                      border: Border.all(
                        color: colors.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Send only Base Sepolia ETH or supported test tokens '
                            'to this address. Assets sent on the wrong network '
                            'may be difficult or impossible to recover.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('Wallet balances', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Available in your wallet for gas fees or adding to savings.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(GisavaRadii.lg),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < overview.assets.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      overview.assets[i].token.symbol,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: colors.forest,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        overview.assets[i].token.name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        overview.assets[i].token.isNative
                                            ? 'Native gas & savings asset'
                                            : 'ERC-20 token on Base Sepolia',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${TokenAmount.format(overview.assets[i].walletBalance, decimals: overview.assets[i].token.decimals)} '
                                  '${overview.assets[i].token.symbol}',
                                  style: GisavaTypography.figureStyle(
                                    context,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _copyAddress(BuildContext context, String address) async {
    await Clipboard.setData(ClipboardData(text: address));
    await HapticFeedback.lightImpact();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Wallet address copied.')));
    }
  }

  Future<void> _openExplorer(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the block explorer.')),
      );
    }
  }
}
