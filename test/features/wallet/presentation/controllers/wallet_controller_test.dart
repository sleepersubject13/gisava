import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/features/wallet/data/privy_wallet_repository_provider.dart';
import 'package:gisava/features/wallet/domain/wallet_repository.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({this.result, this.error});

  final Result<EmbeddedEthereumWallet>? result;
  final Exception? error;

  @override
  Future<Result<EmbeddedEthereumWallet>> getOrCreateEthereumWallet() async {
    if (error != null) throw error!;
    return result!;
  }
}

void main() {
  final wallet = EmbeddedEthereumWallet(
    address: '0x1234567890123456789012345678901234567890',
    hdWalletIndex: 0,
  );

  group('WalletController', () {
    test('returns wallet when repository succeeds', () async {
      final repository = FakeWalletRepository(result: Success(wallet));

      final container = ProviderContainer(
        overrides: [walletRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        walletControllerProvider,
        (previous, next) {},
      );
      addTearDown(subscription.close);

      final result = await container.read(walletControllerProvider.future);

      expect(result, wallet);
    });

    test('stores error when repository returns failure', () async {
      final repository = FakeWalletRepository(
        result: Failure(PrivyException('Wallet creation failed.')),
      );

      final container = ProviderContainer(
        overrides: [walletRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final errorReceived = Completer<void>();

      final subscription = container.listen(walletControllerProvider, (
        previous,
        next,
      ) {
        if (next.hasError && !errorReceived.isCompleted) {
          errorReceived.complete();
        }
      });
      addTearDown(subscription.close);

      await errorReceived.future.timeout(const Duration(seconds: 5));

      final state = container.read(walletControllerProvider);

      expect(state.hasError, isTrue);
      expect(state.error, isA<PrivyException>());
    });

    test('stores error when repository throws', () async {
      final repository = FakeWalletRepository(
        error: Exception('Unexpected error.'),
      );

      final container = ProviderContainer(
        overrides: [walletRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final errorReceived = Completer<void>();

      final subscription = container.listen(walletControllerProvider, (
        previous,
        next,
      ) {
        if (next.hasError && !errorReceived.isCompleted) {
          errorReceived.complete();
        }
      });
      addTearDown(subscription.close);

      await errorReceived.future.timeout(const Duration(seconds: 5));

      final state = container.read(walletControllerProvider);

      expect(state.hasError, isTrue);

      expect(state.error, isA<Exception>());
    });
  });
}
