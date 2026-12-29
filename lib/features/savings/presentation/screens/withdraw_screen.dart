import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/widgets/amount_keypad.dart';
import 'package:gisava/core/widgets/preview_banner.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/transaction_flow_controller.dart';
import 'package:gisava/features/savings/presentation/widgets/transaction_progress_sheet.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key, this.initialTokenId});

  final String? initialTokenId;

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  String? _selectedTokenId;
  String _amountInput = '';
  BigInt? _estimatedFeeWei;
  bool _estimatingFee = false;

  @override
  void initState() {
    super.initState();
    _selectedTokenId = widget.initialTokenId;
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(savingsOverviewProvider);
    final flowState = ref.watch(transactionFlowControllerProvider);
    final previewScenario = ref.watch(devPreviewScenarioProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw savings')),
      body: SafeArea(
        child: overviewAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'We could not load your savings.',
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
                        ref.read(savingsOverviewProvider.notifier).refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (overview) {
            final selected = _resolveSelectedAsset(overview);
            final parsedAmount = TokenAmount.tryParse(
              _amountInput,
              decimals: selected.token.decimals,
            );
            final validationError = _validateWithdrawal(
              overview: overview,
              asset: selected,
              parsedAmount: parsedAmount,
            );

            final canReview =
                overview.isContractConfigured &&
                parsedAmount != null &&
                parsedAmount > BigInt.zero &&
                validationError == null &&
                !flowState.isInFlight;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (previewScenario != PreviewScenario.off) ...[
                          PreviewBanner(
                            scenarioLabel: previewScenario.label,
                            onExit: () => ref
                                .read(devPreviewScenarioProvider.notifier)
                                .setScenario(PreviewScenario.off),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (overview.assets.length > 1) ...[
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final asset in overview.assets)
                                ChoiceChip(
                                  label: Text(asset.token.symbol),
                                  selected: asset.token.id == selected.token.id,
                                  onSelected: flowState.isInFlight
                                      ? null
                                      : (_) {
                                          setState(() {
                                            _selectedTokenId = asset.token.id;
                                            _amountInput = '';
                                            _estimatedFeeWei = null;
                                          });
                                        },
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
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
                              Text(
                                'Amount to withdraw (${selected.token.symbol})',
                                style: theme.textTheme.labelMedium,
                              ),
                              const SizedBox(height: 10),
                              Semantics(
                                label:
                                    'Withdrawal amount ${_amountInput.isEmpty ? '0' : _amountInput} ${selected.token.symbol}',
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _amountInput.isEmpty ? '0' : _amountInput,
                                    style: theme.textTheme.displayLarge
                                        ?.copyWith(
                                          color: _amountInput.isEmpty
                                              ? colors.inkMuted
                                              : colors.ink,
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Saved: ${selected.formattedSaved} ${selected.token.symbol}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(width: 8),
                                  ActionChip(
                                    label: const Text('Max'),
                                    visualDensity: VisualDensity.compact,
                                    onPressed:
                                        selected.hasSavings &&
                                            !flowState.isInFlight
                                        ? () {
                                            HapticFeedback.selectionClick();
                                            setState(() {
                                              _amountInput =
                                                  TokenAmount.formatForInput(
                                                    selected.savedBalance,
                                                    decimals:
                                                        selected.token.decimals,
                                                  );
                                            });
                                            _refreshFeeEstimate(
                                              overview,
                                              selected,
                                            );
                                          }
                                        : null,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Returns to your wallet (${TokenAmount.shortenHex(overview.walletAddress)})',
                                style: theme.textTheme.bodySmall,
                              ),
                              if (_estimatedFeeWei != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Estimated network fee: ${TokenAmount.format(_estimatedFeeWei!, decimals: 18, maxDisplayDecimals: 7)} ETH',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ] else if (_estimatingFee) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Estimating network fee...',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                              if (validationError != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  validationError,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AmountKeypad(
                        enabled: !flowState.isInFlight,
                        onDigit: (digit) =>
                            _onAmountChanged(selected, overview, digit),
                        onDecimal: () =>
                            _onAmountChanged(selected, overview, '.'),
                        onBackspace: () => _onBackspace(selected, overview),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: canReview
                            ? () => _showReviewAndConfirm(
                                overview: overview,
                                asset: selected,
                                amount: parsedAmount,
                              )
                            : null,
                        child: const Text('Review withdrawal'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  SavingsAssetBalance _resolveSelectedAsset(SavingsOverview overview) {
    if (_selectedTokenId != null) {
      final match = overview.assetById(_selectedTokenId!);
      if (match != null) return match;
    }
    return overview.primarySavingsAsset ?? overview.assets.first;
  }

  String? _validateWithdrawal({
    required SavingsOverview overview,
    required SavingsAssetBalance asset,
    required BigInt? parsedAmount,
  }) {
    if (!overview.isContractConfigured) {
      return 'Savings contract address is not configured yet.';
    }
    if (!asset.hasSavings) {
      return 'You do not have saved ${asset.token.symbol} to withdraw.';
    }
    if (_amountInput.isEmpty) {
      return null;
    }
    if (parsedAmount == null) {
      return 'Enter a valid amount (up to ${asset.token.decimals} decimals).';
    }
    if (parsedAmount <= BigInt.zero) {
      return 'Enter an amount greater than zero.';
    }
    if (parsedAmount > asset.savedBalance) {
      return 'Only ${asset.formattedSaved} ${asset.token.symbol} is available in savings.';
    }
    final nativeWallet = overview.nativeAsset?.walletBalance ?? BigInt.zero;
    if (nativeWallet == BigInt.zero) {
      return 'You need a little ETH in your wallet to cover the network fee.';
    }
    return null;
  }

  void _onAmountChanged(
    SavingsAssetBalance asset,
    SavingsOverview overview,
    String key,
  ) {
    final next = appendAmountKey(
      _amountInput,
      key,
      maxDecimals: asset.token.decimals,
    );
    if (next == _amountInput) return;
    setState(() => _amountInput = next);
    _refreshFeeEstimate(overview, asset);
  }

  void _onBackspace(SavingsAssetBalance asset, SavingsOverview overview) {
    final next = removeLastAmountKey(_amountInput);
    if (next == _amountInput) return;
    setState(() => _amountInput = next);
    _refreshFeeEstimate(overview, asset);
  }

  Future<void> _refreshFeeEstimate(
    SavingsOverview overview,
    SavingsAssetBalance asset,
  ) async {
    final parsed = TokenAmount.tryParse(
      _amountInput,
      decimals: asset.token.decimals,
    );
    if (parsed == null ||
        parsed <= BigInt.zero ||
        !overview.isContractConfigured) {
      setState(() {
        _estimatedFeeWei = null;
        _estimatingFee = false;
      });
      return;
    }

    setState(() => _estimatingFee = true);
    final fee = await ref
        .read(savingsRepositoryProvider)
        .estimateWithdrawFee(
          WithdrawalRequest(
            walletAddress: overview.walletAddress,
            token: asset.token,
            amount: parsed,
          ),
        );
    if (!mounted) return;
    setState(() {
      _estimatedFeeWei = fee;
      _estimatingFee = false;
    });
  }

  Future<void> _showReviewAndConfirm({
    required SavingsOverview overview,
    required SavingsAssetBalance asset,
    required BigInt amount,
  }) async {
    final formattedAmount = TokenAmount.format(
      amount,
      decimals: asset.token.decimals,
    );

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = sheetContext.gisavaColors;
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Confirm withdrawal',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your funds will be returned directly to your embedded wallet.',
                  style: theme.textTheme.bodySmall,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Amount', style: theme.textTheme.bodySmall),
                          Text(
                            '$formattedAmount ${asset.token.symbol}',
                            style: GisavaTypography.figureStyle(
                              sheetContext,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Destination', style: theme.textTheme.bodySmall),
                          Text(
                            TokenAmount.shortenHex(overview.walletAddress),
                            style: GisavaTypography.monoStyle(
                              sheetContext,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Network', style: theme.textTheme.bodySmall),
                          Text(
                            overview.networkName,
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                      if (_estimatedFeeWei != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Estimated fee',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              '${TokenAmount.format(_estimatedFeeWei!, decimals: 18, maxDisplayDecimals: 7)} ETH',
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: const Text('Confirm & withdraw'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    ref
        .read(transactionFlowControllerProvider.notifier)
        .submitWithdrawal(token: asset.token, amount: amount);

    final done = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (_) => TransactionProgressSheet(
        title: 'Your money is back in your wallet',
        amountLabel: '$formattedAmount ${asset.token.symbol}',
      ),
    );

    if (done == true && mounted) {
      context.pop();
    }
  }
}
