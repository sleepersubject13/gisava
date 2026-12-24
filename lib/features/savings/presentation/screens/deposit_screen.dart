import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/formatting/token_amount.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/gisava_typography.dart';
import 'package:gisava/core/widgets/amount_keypad.dart';
import 'package:gisava/core/widgets/info_sheet.dart';
import 'package:gisava/core/widgets/preview_banner.dart';
import 'package:gisava/core/widgets/status_badge.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/transaction_flow_controller.dart';
import 'package:gisava/features/savings/presentation/widgets/transaction_progress_sheet.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class DepositScreen extends ConsumerStatefulWidget {
  const DepositScreen({super.key, this.initialTokenId});

  final String? initialTokenId;

  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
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
      appBar: AppBar(
        title: const Text('Add to savings'),
        actions: [
          IconButton(
            onPressed: () {
              showGisavaInfoSheet(
                context,
                title: 'About deposits & approvals',
                summary:
                    'When adding an ERC-20 token such as USDC, you may sign '
                    'two steps: first an approval for the exact deposit amount, '
                    'then the deposit itself.',
                points: const [
                  'ETH deposits require a single transaction plus a small ETH network fee.',
                  'GISAVA requests approval only for the amount you enter, never an unlimited allowance.',
                  'Your funds remain attributed to your wallet address inside the contract.',
                ],
              );
            },
            tooltip: 'Deposit help',
            icon: const Icon(Icons.help_outline_rounded),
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
                  Text(
                    'We could not load your balances.',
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
            final validationError = _validateDeposit(
              overview: overview,
              asset: selected,
              parsedAmount: parsedAmount,
            );
            final needsApproval =
                !selected.token.isNative &&
                parsedAmount != null &&
                parsedAmount > BigInt.zero &&
                selected.allowance < parsedAmount;

            final canReview =
                overview.isContractConfigured &&
                !overview.isContractPaused &&
                selected.isSupportedForDeposit &&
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
                                'Amount to save (${selected.token.symbol})',
                                style: theme.textTheme.labelMedium,
                              ),
                              const SizedBox(height: 10),
                              Semantics(
                                label:
                                    'Deposit amount ${_amountInput.isEmpty ? '0' : _amountInput} ${selected.token.symbol}',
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
                                    'Wallet: ${selected.formattedWallet} ${selected.token.symbol}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(width: 8),
                                  ActionChip(
                                    label: const Text('Max'),
                                    visualDensity: VisualDensity.compact,
                                    onPressed:
                                        selected.hasWalletBalance &&
                                            !flowState.isInFlight
                                        ? () => _fillMax(overview, selected)
                                        : null,
                                  ),
                                ],
                              ),
                              if (needsApproval) ...[
                                const SizedBox(height: 10),
                                StatusBadge(
                                  label:
                                      'Step 1: Approve ${selected.token.symbol}, Step 2: Deposit',
                                  tone: StatusTone.pending,
                                  icon: Icons.verified_user_outlined,
                                  compact: true,
                                ),
                              ],
                              if (_estimatedFeeWei != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Estimated network fee: ${TokenAmount.format(_estimatedFeeWei!, decimals: 18, maxDisplayDecimals: 7)} ETH',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ] else if (_estimatingFee) ...[
                                const SizedBox(height: 10),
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
                                needsApproval: needsApproval,
                              )
                            : null,
                        child: Text(
                          needsApproval
                              ? 'Review approval & deposit'
                              : 'Review deposit',
                        ),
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

  String? _validateDeposit({
    required SavingsOverview overview,
    required SavingsAssetBalance asset,
    required BigInt? parsedAmount,
  }) {
    if (!overview.isContractConfigured) {
      return 'Savings contract address is not configured yet.';
    }
    if (overview.isContractPaused) {
      return 'New deposits are temporarily paused on the contract.';
    }
    if (!asset.isSupportedForDeposit) {
      return '${asset.token.symbol} is not currently enabled for deposits.';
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
    if (parsedAmount > asset.walletBalance) {
      return 'You only have ${asset.formattedWallet} ${asset.token.symbol} in your wallet.';
    }

    final nativeWallet = overview.nativeAsset?.walletBalance ?? BigInt.zero;
    if (nativeWallet == BigInt.zero) {
      return 'You need a little ETH to cover the network fee.';
    }

    if (asset.token.isNative &&
        _estimatedFeeWei != null &&
        parsedAmount + _estimatedFeeWei! > asset.walletBalance) {
      return 'Leave a little ETH in your wallet to cover the network fee.';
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

  Future<void> _fillMax(
    SavingsOverview overview,
    SavingsAssetBalance asset,
  ) async {
    await HapticFeedback.selectionClick();
    var maxAmount = asset.walletBalance;
    if (asset.token.isNative) {
      // Reserve an estimated gas buffer for native ETH deposits so the user
      // still has enough ETH left to pay the transaction fee.
      final probeRequest = DepositRequest(
        walletAddress: overview.walletAddress,
        token: asset.token,
        amount: maxAmount > BigInt.from(2)
            ? maxAmount ~/ BigInt.from(2)
            : maxAmount,
      );
      final fee = await ref
          .read(savingsRepositoryProvider)
          .estimateDepositFee(probeRequest);
      final reserve = (fee ?? BigInt.parse('50000000000000')) * BigInt.from(2);
      if (maxAmount > reserve) {
        maxAmount -= reserve;
      } else {
        maxAmount = BigInt.zero;
      }
      if (mounted) {
        setState(() => _estimatedFeeWei = fee);
      }
    }

    if (!mounted) return;
    setState(() {
      _amountInput = TokenAmount.formatForInput(
        maxAmount,
        decimals: asset.token.decimals,
      );
    });
    await _refreshFeeEstimate(overview, asset);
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
        .estimateDepositFee(
          DepositRequest(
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
    required bool needsApproval,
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
                Text('Confirm deposit', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  'Review the details below before authorizing with your wallet.',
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
                      _ReviewRow(
                        label: 'Amount',
                        value: '$formattedAmount ${asset.token.symbol}',
                        emphasize: true,
                      ),
                      const SizedBox(height: 10),
                      _ReviewRow(label: 'Network', value: overview.networkName),
                      const SizedBox(height: 10),
                      _ReviewRow(
                        label: 'Destination',
                        value: overview.contractAddress == null
                            ? 'GISAVA contract'
                            : TokenAmount.shortenHex(overview.contractAddress!),
                        mono: true,
                      ),
                      if (needsApproval) ...[
                        const SizedBox(height: 10),
                        _ReviewRow(
                          label: 'Token approval',
                          value:
                              '$formattedAmount ${asset.token.symbol} (exact)',
                        ),
                      ],
                      if (_estimatedFeeWei != null) ...[
                        const SizedBox(height: 10),
                        _ReviewRow(
                          label: 'Estimated fee',
                          value:
                              '${TokenAmount.format(_estimatedFeeWei!, decimals: 18, maxDisplayDecimals: 7)} ETH',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: Text(
                    needsApproval
                        ? 'Authorize approval & deposit'
                        : 'Confirm & save',
                  ),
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
        .submitDeposit(token: asset.token, amount: amount);

    final done = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (_) => TransactionProgressSheet(
        title: 'Saved successfully',
        amountLabel: '$formattedAmount ${asset.token.symbol}',
      ),
    );

    if (done == true && mounted) {
      context.pop();
    }
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool emphasize;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        Text(
          value,
          style: mono
              ? GisavaTypography.monoStyle(context, fontSize: 12.5)
              : emphasize
              ? GisavaTypography.figureStyle(context, fontSize: 16)
              : theme.textTheme.titleSmall,
        ),
      ],
    );
  }
}
