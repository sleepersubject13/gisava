import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/auth/data/privy_auth_repository_provider.dart';
import 'package:gisava/features/auth/domain/auth_repository.dart';
import 'package:gisava/features/auth/presentation/controllers/auth_controller.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/domain/savings_repository.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/transaction_flow_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:privy_flutter/privy_flutter.dart';

class _ControlledSavingsRepo implements SavingsRepository {
  final Completer<void> depositGate = Completer<void>();
  int depositCalls = 0;

  static const _eth = ConfiguredToken(
    symbol: 'ETH',
    name: 'Ether',
    decimals: 18,
    isNative: true,
  );

  @override
  Future<SavingsOverview> fetchOverview(String walletAddress) async {
    return SavingsOverview(
      walletAddress: walletAddress,
      assets: [
        SavingsAssetBalance(
          token: _eth,
          savedBalance: BigInt.zero,
          walletBalance: BigInt.from(1000000000000000000),
        ),
      ],
      isContractConfigured: true,
      isContractPaused: false,
      networkName: 'Base Sepolia',
      chainId: 84532,
      fetchedAt: DateTime.now(),
    );
  }

  @override
  Future<BigInt?> estimateDepositFee(DepositRequest request) async => null;

  @override
  Future<BigInt?> estimateWithdrawFee(WithdrawalRequest request) async => null;

  @override
  Future<void> deposit({
    required DepositRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {
    depositCalls++;
    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.pendingConfirmation,
      ),
    );
    await depositGate.future;
    onProgress(
      const TransactionFlowState(step: TransactionLifecycleStep.confirmed),
    );
  }

  @override
  Future<void> withdraw({
    required WithdrawalRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {}
}

class _FakeAuthRepo implements AuthRepository {
  bool loggedOut = false;

  @override
  Future<Result<PrivyUser>> loginWithGoogle() {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
  }
}

void main() {
  test(
    'TransactionFlowController prevents duplicate concurrent deposits',
    () async {
      final repo = _ControlledSavingsRepo();
      final container = ProviderContainer(
        overrides: [
          devPreviewScenarioProvider.overrideWith(
            () => _FixedPreview(PreviewScenario.activeSaver),
          ),
          savingsRepositoryProvider.overrideWithValue(repo),
          activeWalletAddressProvider.overrideWith(
            (ref) async => '0x1234567890123456789012345678901234567890',
          ),
        ],
      );
      addTearDown(container.dispose);

      const token = ConfiguredToken(
        symbol: 'ETH',
        name: 'Ether',
        decimals: 18,
        isNative: true,
      );

      final notifier = container.read(
        transactionFlowControllerProvider.notifier,
      );
      final first = notifier.submitDeposit(
        token: token,
        amount: BigInt.from(1000000),
      );
      // Allow microtasks to enter pendingConfirmation
      await Future<void>.delayed(Duration.zero);
      final second = notifier.submitDeposit(
        token: token,
        amount: BigInt.from(1000000),
      );

      repo.depositGate.complete();
      await Future.wait([first, second]);

      expect(repo.depositCalls, 1);
      expect(
        container.read(transactionFlowControllerProvider).step,
        TransactionLifecycleStep.confirmed,
      );
    },
  );

  test(
    'AuthController.logout resets preview state and delegates logout',
    () async {
      final fakeAuth = _FakeAuthRepo();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeAuth)],
      );
      addTearDown(container.dispose);

      container
          .read(devPreviewScenarioProvider.notifier)
          .setScenario(PreviewScenario.activeSaver);

      await container.read(authControllerProvider.notifier).logout();

      expect(fakeAuth.loggedOut, isTrue);
      expect(container.read(devPreviewScenarioProvider), PreviewScenario.off);
    },
  );
}

class _FixedPreview extends DevPreviewController {
  _FixedPreview(this.initial);
  final PreviewScenario initial;

  @override
  PreviewScenario build() => initial;
}
