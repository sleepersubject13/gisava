import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/transaction_flow_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Displays the live 12-state transaction lifecycle and never presents a
/// submission as confirmed before an on-chain receipt succeeds.
class TransactionProgressSheet extends ConsumerStatefulWidget {
  const TransactionProgressSheet({
    super.key,
    required this.title,
    required this.amountLabel,
  });

  final String title;
  final String amountLabel;

  @override
  ConsumerState<TransactionProgressSheet> createState() =>
      _TransactionProgressSheetState();
}

class _TransactionProgressSheetState
    extends ConsumerState<TransactionProgressSheet> {
  bool _playedHaptic = false;

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(transactionFlowControllerProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    if (flow.step == TransactionLifecycleStep.confirmed && !_playedHaptic) {
      _playedHaptic = true;
      HapticFeedback.mediumImpact();
    }

    final (headline, tone, icon) = switch (flow.step) {
      TransactionLifecycleStep.idle || TransactionLifecycleStep.preparing => (
        'Preparing transaction',
        StatusTone.pending,
        Icons.hourglass_top_rounded,
      ),
      TransactionLifecycleStep.approvalRequired => (
        'Approval required',
        StatusTone.pending,
        Icons.verified_user_outlined,
      ),
      TransactionLifecycleStep.awaitingAuthorization => (
        'Waiting for wallet approval',
        StatusTone.pending,
        Icons.fingerprint_rounded,
      ),
      TransactionLifecycleStep.approvalSubmitted => (
        'Approval submitted',
        StatusTone.pending,
        Icons.schedule_rounded,
      ),
      TransactionLifecycleStep.approvalConfirmed => (
        'Approval confirmed',
        StatusTone.success,
        Icons.check_circle_outline_rounded,
      ),
      TransactionLifecycleStep.transactionSubmitted ||
      TransactionLifecycleStep.pendingConfirmation => (
        'Waiting for confirmation',
        StatusTone.pending,
        Icons.schedule_rounded,
      ),
      TransactionLifecycleStep.confirmed => (
        widget.title,
        StatusTone.success,
        Icons.check_circle_rounded,
      ),
      TransactionLifecycleStep.reverted => (
        'Transaction reverted',
        StatusTone.error,
        Icons.error_outline_rounded,
      ),
      TransactionLifecycleStep.rejectedByUser => (
        'Authorization cancelled',
        StatusTone.neutral,
        Icons.close_rounded,
      ),
      TransactionLifecycleStep.failedBeforeSubmission => (
        'Not submitted',
        StatusTone.error,
        Icons.error_outline_rounded,
      ),
      TransactionLifecycleStep.temporarilyUnableToVerify => (
        'Still checking status',
        StatusTone.warning,
        Icons.sync_problem_rounded,
      ),
    };

    return PopScope(
      canPop: !flow.isInFlight,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StatusBadge(label: headline, tone: tone, icon: icon),
                  const Spacer(),
                  if (flow.isSimulated)
                    const StatusBadge(
                      label: 'Simulated',
                      tone: StatusTone.warning,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(widget.amountLabel, style: theme.textTheme.displayMedium),
              const SizedBox(height: 8),
              Text(
                flow.message ?? 'Processing...',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.inkMuted,
                ),
              ),
              if (flow.isInFlight) ...[
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: colors.surfaceMuted,
                    color: colors.forest,
                  ),
                ),
              ],
              if (flow.txHash != null || flow.feeWei != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(GisavaRadii.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      if (flow.txHash != null)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Transaction',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              TokenAmount.shortenHex(
                                flow.txHash!,
                                prefix: 8,
                                suffix: 6,
                              ),
                              style: GisavaTypography.monoStyle(
                                context,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      if (flow.feeWei != null) ...[
                        if (flow.txHash != null) const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              flow.step == TransactionLifecycleStep.confirmed
                                  ? 'Network fee paid'
                                  : 'Estimated max fee',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              '${TokenAmount.format(flow.feeWei!, decimals: 18, maxDisplayDecimals: 8)} ETH',
                              style: GisavaTypography.monoStyle(
                                context,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (flow.explorerUrl != null && !flow.isSimulated) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(flow.explorerUrl!);
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('View on Base Sepolia explorer'),
                ),
                const SizedBox(height: 10),
              ],
              if (!flow.isInFlight)
                FilledButton(
                  onPressed: () {
                    final succeeded =
                        flow.step == TransactionLifecycleStep.confirmed;
                    ref
                        .read(transactionFlowControllerProvider.notifier)
                        .reset();
                    Navigator.of(context).pop(succeeded);
                  },
                  child: Text(
                    flow.step == TransactionLifecycleStep.confirmed
                        ? 'Done'
                        : 'Close',
                  ),
                )
              else
                Text(
                  'Please keep this screen open while your transaction is processing.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
