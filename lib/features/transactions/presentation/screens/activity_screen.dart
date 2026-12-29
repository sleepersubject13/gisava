import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/theme/theme_controller.dart';
import 'package:gisava/core/widgets/preview_banner.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/domain/activity_record.dart';
import 'package:gisava/features/transactions/presentation/controllers/activity_controller.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

enum _ActivityFilter { all, savings, approvals }

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final activityAsync = ref.watch(activityControllerProvider);
    final hideBalances = ref.watch(
      appAppearanceProvider.select((s) => s.hideBalances),
    );
    final previewScenario = ref.watch(devPreviewScenarioProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(activityControllerProvider.notifier).refresh(),
            tooltip: 'Refresh activity',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: activityAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    size: 42,
                    color: colors.error,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'We could not load your activity.',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        ref.read(activityControllerProvider.notifier).refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (records) {
            final filtered = records.where((record) {
              return switch (_filter) {
                _ActivityFilter.all => true,
                _ActivityFilter.savings =>
                  record.kind == ActivityKind.deposit ||
                      record.kind == ActivityKind.withdrawal,
                _ActivityFilter.approvals =>
                  record.kind == ActivityKind.approval,
              };
            }).toList();

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(activityControllerProvider.notifier).refresh(),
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
                    const SizedBox(height: 14),
                  ],
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _filter == _ActivityFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = _ActivityFilter.all),
                      ),
                      ChoiceChip(
                        label: const Text('Savings'),
                        selected: _filter == _ActivityFilter.savings,
                        onSelected: (_) =>
                            setState(() => _filter = _ActivityFilter.savings),
                      ),
                      ChoiceChip(
                        label: const Text('Approvals'),
                        selected: _filter == _ActivityFilter.approvals,
                        onSelected: (_) =>
                            setState(() => _filter = _ActivityFilter.approvals),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Shows transactions started from GISAVA on this device, '
                    'checked against Base Sepolia receipts.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(GisavaRadii.lg),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 36,
                            color: colors.inkMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No activity here yet',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'When you approve tokens, add savings, or withdraw '
                            'to your wallet, each transaction appears here.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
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
                          for (var i = 0; i < filtered.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            _ActivityListTile(
                              record: filtered[i],
                              hideBalances: hideBalances,
                              onTap: () =>
                                  _showDetailSheet(context, filtered[i]),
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

  void _showDetailSheet(BuildContext context, ActivityRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = sheetContext.gisavaColors;
        final theme = Theme.of(sheetContext);
        final (statusLabel, tone) = _statusMeta(record.status);
        final kindLabel = switch (record.kind) {
          ActivityKind.deposit => 'Deposit to GISAVA',
          ActivityKind.withdrawal => 'Withdrawal to wallet',
          ActivityKind.approval => 'ERC-20 token approval',
        };

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    StatusBadge(label: statusLabel, tone: tone),
                    const Spacer(),
                    if (record.isSimulated)
                      const StatusBadge(
                        label: 'Simulated',
                        tone: StatusTone.warning,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  kindLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.formattedAmount} ${record.assetSymbol}',
                  style: theme.textTheme.displayMedium,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(GisavaRadii.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Date',
                        value: DateFormat('MMM d, yyyy  h:mm a')
                            .format(record.timestamp),
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(label: 'Network', value: record.networkName),
                      if (record.fromAddress != null) ...[
                        const SizedBox(height: 10),
                        _DetailRow(
                          label: 'From',
                          value: TokenAmount.shortenHex(record.fromAddress!),
                          mono: true,
                        ),
                      ],
                      if (record.toAddress != null) ...[
                        const SizedBox(height: 10),
                        _DetailRow(
                          label: 'To',
                          value: TokenAmount.shortenHex(record.toAddress!),
                          mono: true,
                        ),
                      ],
                      if (record.formattedFeeEth != null) ...[
                        const SizedBox(height: 10),
                        _DetailRow(
                          label: 'Network fee',
                          value: record.formattedFeeEth!,
                        ),
                      ],
                      if (record.txHash != null) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: record.txHash!),
                            );
                            ScaffoldMessenger.of(sheetContext).showSnackBar(
                              const SnackBar(
                                content: Text('Transaction hash copied.'),
                              ),
                            );
                          },
                          child: _DetailRow(
                            label: 'Tx hash (tap to copy)',
                            value: TokenAmount.shortenHex(
                              record.txHash!,
                              prefix: 8,
                              suffix: 6,
                            ),
                            mono: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (record.note != null) ...[
                  const SizedBox(height: 12),
                  Text(record.note!, style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: 18),
                if (record.explorerUrl != null && !record.isSimulated) ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      final uri = Uri.parse(record.explorerUrl!);
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('View on Base Sepolia explorer'),
                  ),
                  const SizedBox(height: 10),
                ],
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  (String, StatusTone) _statusMeta(ActivityStatus status) {
    return switch (status) {
      ActivityStatus.confirmed => ('Confirmed', StatusTone.success),
      ActivityStatus.pending => ('Pending', StatusTone.pending),
      ActivityStatus.reverted => ('Reverted', StatusTone.error),
      ActivityStatus.uncertain => ('Checking', StatusTone.warning),
    };
  }
}

class _ActivityListTile extends StatelessWidget {
  const _ActivityListTile({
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

    final (icon, title, prefix) = switch (record.kind) {
      ActivityKind.deposit => (
        Icons.arrow_upward_rounded,
        'Added to savings',
        '+',
      ),
      ActivityKind.withdrawal => (
        Icons.arrow_downward_rounded,
        'Withdrew to wallet',
        '-',
      ),
      ActivityKind.approval => (
        Icons.verified_user_outlined,
        'Approved ${record.assetSymbol}',
        '',
      ),
    };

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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: colors.forest),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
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
                    color:
                        record.kind == ActivityKind.deposit &&
                            record.status == ActivityStatus.confirmed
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: mono
                ? GisavaTypography.monoStyle(context, fontSize: 12.5)
                : theme.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
