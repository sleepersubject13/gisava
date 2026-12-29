import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/presentation/controllers/activity_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_balance_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

class _NoOpPreviewSigner implements EthereumTransactionSigner {
  const _NoOpPreviewSigner();

  @override
  Future<Uint8List> signTransaction(
    Map<String, dynamic> transactionPayload,
  ) async {
    return Uint8List(0);
  }
}

/// Manages deposit and withdrawal transaction execution and prevents duplicate
/// concurrent submissions while an operation is already in flight.
class TransactionFlowController extends Notifier<TransactionFlowState> {
  bool _submitting = false;

  @override
  TransactionFlowState build() => const TransactionFlowState();

  void reset() {
    if (_submitting) return;
    state = const TransactionFlowState();
  }

  Future<void> submitDeposit({
    required ConfiguredToken token,
    required BigInt amount,
  }) async {
    if (_submitting || state.isInFlight) return;
    _submitting = true;

    try {
      final repository = ref.read(savingsRepositoryProvider);
      final address = await ref.read(activeWalletAddressProvider.future);
      final signer = await _resolveSigner();

      await repository.deposit(
        request: DepositRequest(
          walletAddress: address,
          token: token,
          amount: amount,
        ),
        signer: signer,
        onProgress: (nextState) {
          state = nextState;
        },
      );

      await _refreshBalancesAndActivity();
    } catch (error) {
      state = TransactionFlowState(
        step: TransactionLifecycleStep.failedBeforeSubmission,
        message: error.toString(),
      );
    } finally {
      _submitting = false;
    }
  }

  Future<void> submitWithdrawal({
    required ConfiguredToken token,
    required BigInt amount,
  }) async {
    if (_submitting || state.isInFlight) return;
    _submitting = true;

    try {
      final repository = ref.read(savingsRepositoryProvider);
      final address = await ref.read(activeWalletAddressProvider.future);
      final signer = await _resolveSigner();

      await repository.withdraw(
        request: WithdrawalRequest(
          walletAddress: address,
          token: token,
          amount: amount,
        ),
        signer: signer,
        onProgress: (nextState) {
          state = nextState;
        },
      );

      await _refreshBalancesAndActivity();
    } catch (error) {
      state = TransactionFlowState(
        step: TransactionLifecycleStep.failedBeforeSubmission,
        message: error.toString(),
      );
    } finally {
      _submitting = false;
    }
  }

  Future<EthereumTransactionSigner> _resolveSigner() async {
    final preview = ref.read(devPreviewScenarioProvider);
    if (preview != PreviewScenario.off) {
      return const _NoOpPreviewSigner();
    }
    final wallet = await ref.read(walletControllerProvider.future);
    return PrivyEthereumTransactionSigner(wallet: wallet);
  }

  Future<void> _refreshBalancesAndActivity() async {
    ref.invalidate(walletBalanceControllerProvider);
    await ref.read(savingsOverviewProvider.notifier).refresh();
    ref.invalidate(activityControllerProvider);
  }
}

final transactionFlowControllerProvider =
    NotifierProvider<TransactionFlowController, TransactionFlowState>(
      TransactionFlowController.new,
    );
