import 'package:gisava/app/router/app_routes.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/theme/theme_controller.dart';
import 'package:gisava/core/widgets/gisava_mark.dart';
import 'package:gisava/core/widgets/info_sheet.dart';
import 'package:gisava/core/widgets/preview_banner.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/goals_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(savingsOverviewProvider);
    final goalsAsync = ref.watch(goalsControllerProvider);
    final hideBalances = ref.watch(
      appAppearanceProvider.select((s) => s.hideBalances),
    );
    final previewScenario = ref.watch(devPreviewScenarioProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Savings'),
        actions: [
          IconButton(
            onPressed: () {
              showGisavaInfoSheet(
                context,
                title: 'How GISAVA savings work',
                summary:
                    'Balances shown here are held in the GISAVA smart contract '
                    'under your wallet address. You can deposit or withdraw '
                    'whenever you like.',
                points: const [
                  'Deposits do not earn interest or guaranteed returns.',
                  'Withdrawals always return funds directly to your embedded wallet.',
                  'If contract deposits are ever paused by the owner, withdrawals remain open.',
                  'Personal goals are stored on this device only to help you track targets.',
                ],
              );
            },
            tooltip: 'How savings work',
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            onPressed: () =>
                ref.read(savingsOverviewProvider.notifier).refresh(),
            tooltip: 'Refresh savings',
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
                  Icon(Icons.cloud_off_rounded, size: 42, color: colors.error),
                  const SizedBox(height: 16),
                  Text(
                    'Unable to load savings balances',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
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
                  if (!overview.isContractConfigured) ...[
                    _ContractPendingBanner(
                      configurationError: overview.configurationError,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (overview.isContractPaused) ...[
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
                        children: [
                          Icon(
                            Icons.pause_circle_outline_rounded,
                            color: colors.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'New deposits are currently paused on the contract. '
                              'Withdrawals remain available.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              overview.isContractConfigured &&
                                  !overview.isContractPaused
                              ? () => context.push(AppRoutes.deposit)
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Save money'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              overview.isContractConfigured &&
                                  overview.hasAnySavings
                              ? () => context.push(AppRoutes.withdraw)
                              : null,
                          icon: const Icon(
                            Icons.arrow_downward_rounded,
                            size: 18,
                          ),
                          label: const Text('Withdraw'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Saved by asset', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Your balances inside the GISAVA contract on ${overview.networkName}.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (final asset in overview.assets) ...[
                    _SavingsAssetTile(
                      asset: asset,
                      hideBalances: hideBalances,
                      contractConfigured: overview.isContractConfigured,
                      contractPaused: overview.isContractPaused,
                      onDeposit: () => context.push(
                        AppRoutes.deposit,
                        extra: asset.token.id,
                      ),
                      onWithdraw: () => context.push(
                        AppRoutes.withdraw,
                        extra: asset.token.id,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal goals',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              'Saved on this device only. Your on-chain balance stays flexible.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _showAddGoalDialog(context, ref, overview),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('New goal'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  goalsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (goals) {
                      if (goals.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(GisavaRadii.lg),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: colors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.flag_outlined,
                                  color: colors.forest,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Give your savings a name',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Optional reminders like Emergency buffer or Courses.',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final goal in goals) ...[
                            _GoalCard(
                              goal: goal,
                              overview: overview,
                              hideBalances: hideBalances,
                              onDelete: () => ref
                                  .read(goalsControllerProvider.notifier)
                                  .removeGoal(goal.id),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showAddGoalDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsOverview overview,
  ) async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    var selectedAsset = overview.primarySavingsAsset ?? overview.assets.first;
    String? validationError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final theme = Theme.of(sheetContext);
            final colors = sheetContext.gisavaColors;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  4,
                  24,
                  MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create a personal goal',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'This is a personal target stored locally on your device. '
                      'It does not lock your funds.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Goal name',
                        hintText: 'e.g. Emergency buffer, New laptop',
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (overview.assets.length > 1) ...[
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final asset in overview.assets)
                            ChoiceChip(
                              label: Text(asset.token.symbol),
                              selected:
                                  asset.token.id == selectedAsset.token.id,
                              onSelected: (_) {
                                setSheetState(() => selectedAsset = asset);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            'Target amount (${selectedAsset.token.symbol})',
                        hintText: selectedAsset.token.isNative ? '0.5' : '250',
                      ),
                    ),
                    if (validationError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        validationError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final parsed = TokenAmount.tryParse(
                          amountController.text,
                          decimals: selectedAsset.token.decimals,
                        );
                        if (name.isEmpty) {
                          setSheetState(
                            () => validationError =
                                'Enter a short name for this goal.',
                          );
                          return;
                        }
                        if (parsed == null || parsed <= BigInt.zero) {
                          setSheetState(
                            () => validationError = 'Enter a valid target amount greater than zero.',
                          );
                          return;
                        }

                        await ref
                            .read(goalsControllerProvider.notifier)
                            .addGoal(
                              name: name,
                              targetAmount: parsed,
                              assetSymbol: selectedAsset.token.symbol,
                              decimals: selectedAsset.token.decimals,
                            );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('Save goal'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    amountController.dispose();
  }
}

class _ContractPendingBanner extends StatelessWidget {
  const _ContractPendingBanner({this.configurationError});

  final String? configurationError;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(GisavaRadii.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge(
            label: 'Contract address not set',
            tone: StatusTone.warning,
          ),
          const SizedBox(height: 10),
          Text(
            configurationError ??
                'Set GISAVA_CONTRACT_ADDRESS in .env.local after deploying '
                    'Gisava.sol to Base Sepolia to enable live deposits and withdrawals.',
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _SavingsAssetTile extends StatelessWidget {
  const _SavingsAssetTile({
    required this.asset,
    required this.hideBalances,
    required this.contractConfigured,
    required this.contractPaused,
    required this.onDeposit,
    required this.onWithdraw,
  });

  final SavingsAssetBalance asset;
  final bool hideBalances;
  final bool contractConfigured;
  final bool contractPaused;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final savedText = hideBalances
        ? '•••• ${asset.token.symbol}'
        : '${asset.formattedSaved} ${asset.token.symbol}';
    final walletText = hideBalances
        ? '•••• ${asset.token.symbol}'
        : '${asset.formattedWallet} ${asset.token.symbol}';

    return Container(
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
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.leafSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    asset.token.symbol,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(asset.token.name, style: theme.textTheme.titleMedium),
                    Text(
                      'In wallet: $walletText',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    savedText,
                    style: GisavaTypography.figureStyle(context, fontSize: 18),
                  ),
                  Text('Saved', style: theme.textTheme.labelSmall),
                ],
              ),
            ],
          ),
          if (contractConfigured && !asset.isSupportedForDeposit) ...[
            const SizedBox(height: 12),
            StatusBadge(
              label: contractPaused
                  ? 'Deposits paused'
                  : 'Deposits disabled for ${asset.token.symbol}',
              tone: StatusTone.warning,
              compact: true,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: contractConfigured && asset.isSupportedForDeposit
                      ? onDeposit
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  child: const Text('Add'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: contractConfigured && asset.hasSavings
                      ? onWithdraw
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  child: const Text('Withdraw'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.overview,
    required this.hideBalances,
    required this.onDelete,
  });

  final SavingsGoal goal;
  final SavingsOverview overview;
  final bool hideBalances;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final matchingAsset = overview.assets
        .where((a) => a.token.symbol == goal.assetSymbol)
        .firstOrNull;
    final currentBalance = matchingAsset?.savedBalance ?? BigInt.zero;
    final progress = goal.progressForBalance(currentBalance);
    final reached = currentBalance >= goal.targetAmount;

    return Container(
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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      hideBalances
                          ? 'Target: •••• ${goal.assetSymbol}'
                          : '${TokenAmount.format(currentBalance, decimals: goal.decimals)} of ${goal.formattedTarget} ${goal.assetSymbol}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (reached)
                const StatusBadge(
                  label: 'Target reached',
                  tone: StatusTone.success,
                  compact: true,
                ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Remove goal',
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AccumulationMosaic(fillFraction: progress, height: 42),
        ],
      ),
    );
  }
}
