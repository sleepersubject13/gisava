import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:gisava/features/transactions/domain/activity_record.dart';
import 'package:gisava/features/transactions/presentation/controllers/activity_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(savingsOverviewProvider);
    final activityAsync = ref.watch(activityControllerProvider);
    final goalsAsync = ref.watch(goalsControllerProvider);
    final appearance = ref.watch(appAppearanceProvider);
    final previewScenario = ref.watch(devPreviewScenarioProvider);

    return Scaffold(
      body: SafeArea(
        child: overviewAsync.when(
          loading: () => _HomeLoadingSkeleton(),
          error: (error, _) {
            final previous = overviewAsync.asData?.value;
            if (previous != null) {
              return _HomeContent(
                overview: previous,
                activities: activityAsync.asData?.value ?? const [],
                goals: goalsAsync.asData?.value ?? const [],
                hideBalances: appearance.hideBalances,
                previewScenario: previewScenario,
                staleWarning: error.toString(),
              );
            }
            return _HomeErrorView(
              message: error.toString(),
              onRetry: () =>
                  ref.read(savingsOverviewProvider.notifier).refresh(),
              onOpenWallet: () => context.push(AppRoutes.wallet),
            );
          },
          data: (overview) => _HomeContent(
            overview: overview,
            activities: activityAsync.asData?.value ?? const [],
            goals: goalsAsync.asData?.value ?? const [],
            hideBalances: appearance.hideBalances,
            previewScenario: previewScenario,
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.overview,
    required this.activities,
    required this.goals,
    required this.hideBalances,
    required this.previewScenario,
    this.staleWarning,
  });

  final SavingsOverview overview;
  final List<ActivityRecord> activities;
  final List<SavingsGoal> goals;
  final bool hideBalances;
  final PreviewScenario previewScenario;
  final String? staleWarning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final primaryAsset = overview.primarySavingsAsset;
    final pendingActivities = activities
        .where(
          (a) =>
              a.status == ActivityStatus.pending ||
              a.status == ActivityStatus.uncertain,
        )
        .toList();
    final confirmedDepositCount = activities
        .where(
          (a) =>
              a.kind == ActivityKind.deposit &&
              a.status == ActivityStatus.confirmed,
        )
        .length;

    double mosaicFill = 0;
    if (goals.isNotEmpty && primaryAsset != null) {
      final matching = overview.assets
          .where((a) => a.token.symbol == goals.first.assetSymbol)
          .firstOrNull;
      mosaicFill = goals.first.progressForBalance(
        matching?.savedBalance ?? BigInt.zero,
      );
    } else if (overview.hasAnySavings) {
      mosaicFill = (confirmedDepositCount.clamp(1, 14)) / 21.0;
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(savingsOverviewProvider.notifier).refresh();
        await ref.read(activityControllerProvider.notifier).refresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              const GisavaMark(size: 32),
              const SizedBox(width: 10),
              Text(
                'GISAVA',
                style: theme.textTheme.titleLarge?.copyWith(
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              StatusBadge(
                label: overview.networkName,
                tone: StatusTone.neutral,
                icon: Icons.hub_outlined,
                compact: true,
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref.read(appAppearanceProvider.notifier).toggleHideBalances();
                },
                tooltip: hideBalances ? 'Show balances' : 'Hide balances',
                icon: Icon(
                  hideBalances
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (previewScenario != PreviewScenario.off) ...[
            PreviewBanner(
              scenarioLabel: previewScenario.label,
              onExit: () => ref
                  .read(devPreviewScenarioProvider.notifier)
                  .setScenario(PreviewScenario.off),
            ),
            const SizedBox(height: 14),
          ],
          if (staleWarning != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.warningSoft,
                borderRadius: BorderRadius.circular(GisavaRadii.md),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.sync_problem_rounded,
                    size: 18,
                    color: colors.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Showing last loaded balances. Pull to refresh when connected.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _SavingsHero(
            overview: overview,
            primaryAsset: primaryAsset,
            hideBalances: hideBalances,
            mosaicFill: mosaicFill,
            confirmedDepositCount: confirmedDepositCount,
            onInfoTap: () => showGisavaInfoSheet(
              context,
              title: 'Wallet vs. savings balance',
              summary:
                  'GISAVA keeps your spending wallet and your savings contract '
                  'clearly separate.',
              points: const [
                'In GISAVA savings: funds held by the GISAVA smart contract for your address.',
                'In your embedded wallet: funds sitting in your wallet, ready to save or cover network fees.',
                'You can withdraw your savings back to your wallet whenever you choose.',
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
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
                flex: 2,
                child: OutlinedButton(
                  onPressed:
                      overview.isContractConfigured && overview.hasAnySavings
                      ? () => context.push(AppRoutes.withdraw)
                      : null,
                  child: const Text('Withdraw'),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Receive to wallet',
                child: OutlinedButton(
                  onPressed: () => context.push(AppRoutes.wallet),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size(52, 52),
                  ),
                  child: const Icon(Icons.qr_code_2_rounded, size: 22),
                ),
              ),
            ],
          ),
          if (!overview.isContractConfigured) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(GisavaRadii.md),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 19,
                    color: colors.inkMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      overview.configurationError ??
                          'Savings contract address is not configured yet. '
                              'Your live Base Sepolia wallet still works below, '
                              'or you can explore simulated states in Settings.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (pendingActivities.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PendingBanner(
              count: pendingActivities.length,
              onTap: () => context.go(AppRoutes.activity),
            ),
          ],
          const SizedBox(height: 24),
          _WalletSummarySection(
            overview: overview,
            hideBalances: hideBalances,
            onOpenWallet: () => context.push(AppRoutes.wallet),
          ),
          if (goals.isNotEmpty) ...[
            const SizedBox(height: 20),
            _PersonalGoalStrip(
              goal: goals.first,
              overview: overview,
              hideBalances: hideBalances,
              onOpenSavings: () => context.go(AppRoutes.savings),
            ),
          ],
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent activity', style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: () => context.go(AppRoutes.activity),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (activities.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'No deposits or withdrawals recorded yet. Your activity will appear here as you save.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.inkMuted,
                ),
              ),
            )
          else
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < activities.take(3).length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _RecentActivityRow(
                      record: activities[i],
                      hideBalances: hideBalances,
                      onTap: () => context.go(AppRoutes.activity),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.overview,
    required this.primaryAsset,
    required this.hideBalances,
    required this.mosaicFill,
    required this.confirmedDepositCount,
    required this.onInfoTap,
  });

  final SavingsOverview overview;
  final SavingsAssetBalance? primaryAsset;
  final bool hideBalances;
  final double mosaicFill;
  final int confirmedDepositCount;
  final VoidCallback onInfoTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final duration = GisavaMotion.duration(context, GisavaMotion.medium);

    final primarySymbol = primaryAsset?.token.symbol ?? 'ETH';
    final primarySaved = primaryAsset?.savedBalance ?? BigInt.zero;
    final primaryText = hideBalances
        ? '••••••'
        : '${TokenAmount.format(primarySaved, decimals: primaryAsset?.token.decimals ?? 18)} $primarySymbol';

    final otherAssets = overview.assets
        .where((a) => a.token.id != primaryAsset?.token.id)
        .toList();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(GisavaRadii.xl),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'In GISAVA savings',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.inkMuted,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onInfoTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: colors.inkMuted,
                  ),
                ),
              ),
              const Spacer(),
              if (overview.hasAnySavings)
                const StatusBadge(
                  label: 'Active savings',
                  tone: StatusTone.success,
                  compact: true,
                )
              else
                const StatusBadge(
                  label: 'Ready to start',
                  tone: StatusTone.neutral,
                  icon: Icons.spa_outlined,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: duration,
            child: Text(
              primaryText,
              key: ValueKey(primaryText),
              style: theme.textTheme.displayLarge,
            ),
          ),
          if (otherAssets.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final asset in otherAssets)
                  Text(
                    hideBalances
                        ? '+ •••• ${asset.token.symbol}'
                        : '+ ${asset.formattedSaved} ${asset.token.symbol}',
                    style: GisavaTypography.figureStyle(
                      context,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.inkMuted,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          AccumulationMosaic(
            fillFraction: mosaicFill,
            depositCount: confirmedDepositCount,
            height: 76,
          ),
          const SizedBox(height: 12),
          Text(
            overview.hasAnySavings
                ? 'A little more, every day. Your savings stay under your wallet address.'
                : 'Start with any amount whenever you are ready. Every deposit adds up.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _WalletSummarySection extends StatelessWidget {
  const _WalletSummarySection({
    required this.overview,
    required this.hideBalances,
    required this.onOpenWallet,
  });

  final SavingsOverview overview;
  final bool hideBalances;
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return InkWell(
      onTap: onOpenWallet,
      borderRadius: BorderRadius.circular(GisavaRadii.lg),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.surfaceMuted.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(GisavaRadii.lg),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 19,
                  color: colors.forest,
                ),
                const SizedBox(width: 8),
                Text(
                  'In your embedded wallet',
                  style: theme.textTheme.titleSmall,
                ),
                const Spacer(),
                Text(
                  TokenAmount.shortenHex(overview.walletAddress),
                  style: GisavaTypography.monoStyle(
                    context,
                    fontSize: 12,
                    color: colors.inkMuted,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                for (final asset in overview.assets)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hideBalances
                            ? '•••• ${asset.token.symbol}'
                            : '${asset.formattedWallet} ${asset.token.symbol}',
                        style: GisavaTypography.figureStyle(
                          context,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        asset.token.isNative ? 'Available + gas' : 'Available',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(GisavaRadii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.pendingSoft,
          borderRadius: BorderRadius.circular(GisavaRadii.md),
          border: Border.all(color: colors.pending.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.pending,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                count == 1
                    ? '1 transaction awaiting confirmation'
                    : '$count transactions awaiting confirmation',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: colors.pending),
          ],
        ),
      ),
    );
  }
}

class _PersonalGoalStrip extends StatelessWidget {
  const _PersonalGoalStrip({
    required this.goal,
    required this.overview,
    required this.hideBalances,
    required this.onOpenSavings,
  });

  final SavingsGoal goal;
  final SavingsOverview overview;
  final bool hideBalances;
  final VoidCallback onOpenSavings;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final saved =
        overview.assets
            .where((a) => a.token.symbol == goal.assetSymbol)
            .firstOrNull
            ?.savedBalance ??
        BigInt.zero;
    final progress = goal.progressForBalance(saved);

    return InkWell(
      onTap: onOpenSavings,
      borderRadius: BorderRadius.circular(GisavaRadii.lg),
      child: Container(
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
                Text(goal.name, style: theme.textTheme.titleSmall),
                const SizedBox(width: 8),
                Text('Personal goal', style: theme.textTheme.labelSmall),
                const Spacer(),
                Text(
                  hideBalances
                      ? '•••• ${goal.assetSymbol}'
                      : '${TokenAmount.format(saved, decimals: goal.decimals)} / ${goal.formattedTarget} ${goal.assetSymbol}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: colors.surfaceMuted,
                color: colors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityRow extends StatelessWidget {
  const _RecentActivityRow({
    required this.record,
    required this.hideBalances,
    required this.onTap,
  });

  final ActivityRecord record;
  final bool hideBalances;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final label = switch (record.kind) {
      ActivityKind.deposit => 'Added to savings',
      ActivityKind.withdrawal => 'Withdrew to wallet',
      ActivityKind.approval => 'Approved ${record.assetSymbol}',
    };
    final prefix = record.kind == ActivityKind.deposit
        ? '+'
        : record.kind == ActivityKind.withdrawal
        ? '-'
        : '';

    final (statusLabel, tone) = switch (record.status) {
      ActivityStatus.confirmed => ('Confirmed', StatusTone.success),
      ActivityStatus.pending => ('Pending', StatusTone.pending),
      ActivityStatus.reverted => ('Reverted', StatusTone.error),
      ActivityStatus.uncertain => ('Checking', StatusTone.warning),
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('MMM d, h:mm a').format(record.timestamp),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hideBalances
                      ? '•••• ${record.assetSymbol}'
                      : '$prefix${record.formattedAmount} ${record.assetSymbol}',
                  style: GisavaTypography.figureStyle(
                    context,
                    fontSize: 15,
                    color: record.kind == ActivityKind.deposit
                        ? colors.success
                        : colors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge(label: statusLabel, tone: tone, compact: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeLoadingSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    Widget block(double height) => Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(GisavaRadii.lg),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        block(28),
        const SizedBox(height: 20),
        block(230),
        const SizedBox(height: 16),
        block(52),
        const SizedBox(height: 24),
        block(110),
        const SizedBox(height: 20),
        block(140),
      ],
    );
  }
}

class _HomeErrorView extends StatelessWidget {
  const _HomeErrorView({
    required this.message,
    required this.onRetry,
    required this.onOpenWallet,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 46, color: colors.error),
            const SizedBox(height: 16),
            Text(
              'We could not load your savings yet.',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.inkMuted,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onOpenWallet,
              child: const Text('View wallet address'),
            ),
          ],
        ),
      ),
    );
  }
}
