import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/features/wallet/data/web3_wallet_balance_repository_provider.dart';
import 'package:gisava/features/wallet/domain/wallet_balance_repository.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_balance_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

class FakeWalletBalanceRepository implements WalletBalanceRepository {
  FakeWalletBalanceRepository({this.balance, this.error});

  final BigInt? balance;
  final Exception? error;

  @override
  Future<BigInt> getNativeBalance(String walletAddress) async {
    if (error != null) throw error!;
    return balance!;
  }
}

class FakeWalletController extends WalletController {
  FakeWalletController(this.wallet);

  final EmbeddedEthereumWallet wallet;

  @override
  Future<EmbeddedEthereumWallet> build() async => wallet;
}

void main() {
  final wallet = EmbeddedEthereumWallet(
    address: '0x1234567890123456789012345678901234567890',
    hdWalletIndex: 0,
  );

  group('WalletBalanceController', () {
    test('returns native balance when repository succeeds', () async {
      final repository = FakeWalletBalanceRepository(
        balance: BigInt.from(1000000000000000000),
      );

      final container = ProviderContainer(
        overrides: [
          walletBalanceRepositoryProvider.overrideWithValue(repository),
          walletControllerProvider.overrideWith(
            () => FakeWalletController(wallet),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        walletBalanceControllerProvider,
        (previous, next) {},
      );
      addTearDown(subscription.close);

      final result = await container.read(
        walletBalanceControllerProvider.future,
      );

      expect(result, BigInt.from(1000000000000000000));
    });

    test('returns zero when wallet has no native balance', () async {
      final repository = FakeWalletBalanceRepository(balance: BigInt.zero);

      final container = ProviderContainer(
        overrides: [
          walletBalanceRepositoryProvider.overrideWithValue(repository),
          walletControllerProvider.overrideWith(
            () => FakeWalletController(wallet),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        walletBalanceControllerProvider.future,
      );

      expect(result, BigInt.zero);
    });

    test('stores error when repository throws', () async {
      final repository = FakeWalletBalanceRepository(
        error: Exception('Failed to retrieve native balance.'),
      );

      final container = ProviderContainer(
        overrides: [
          walletBalanceRepositoryProvider.overrideWithValue(repository),
          walletControllerProvider.overrideWith(
            () => FakeWalletController(wallet),
          ),
        ],
      );
      addTearDown(container.dispose);

      final errorReceived = Completer<void>();

      final subscription = container.listen(walletBalanceControllerProvider, (
        previous,
        next,
      ) {
        if (next.hasError && !errorReceived.isCompleted) {
          errorReceived.complete();
        }
      });
      addTearDown(subscription.close);

      await errorReceived.future.timeout(const Duration(seconds: 5));

      final state = container.read(walletBalanceControllerProvider);

      expect(state.hasError, isTrue);
      expect(state.error, isA<Exception>());
    });
  });
}
