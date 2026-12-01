import 'package:flutter_test/flutter_test.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/features/wallet/data/privy_wallet_repository.dart';

class FakePrivyUser implements PrivyUser {
  FakePrivyUser({required this.wallets, required this.createWallet});

  final List<EmbeddedEthereumWallet> wallets;
  final Future<Result<EmbeddedEthereumWallet>> Function() createWallet;

  int createWalletCallCount = 0;

  @override
  List<EmbeddedEthereumWallet> get embeddedEthereumWallets => wallets;

  @override
  Future<Result<EmbeddedEthereumWallet>> createEthereumWallet({
    bool allowAdditional = false,
  }) {
    createWalletCallCount++;
    return createWallet();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PrivyWalletRepository', () {
    late EmbeddedEthereumWallet wallet;

    setUp(() {
      wallet = EmbeddedEthereumWallet(
        address: '0x1234567890123456789012345678901234567890',
        hdWalletIndex: 0,
      );
    });

    test('returns an existing wallet without creating another', () async {
      final user = FakePrivyUser(
        wallets: [wallet],
        createWallet: () async => Success(wallet),
      );

      final repository = PrivyWalletRepository(getUser: () async => user);

      final result = await repository.getOrCreateEthereumWallet();

      expect(result, isA<Success<EmbeddedEthereumWallet>>());
      expect(user.createWalletCallCount, 0);

      result.fold(
        onSuccess: (value) => expect(value, same(wallet)),
        onFailure: (_) => fail('Expected an existing wallet'),
      );
    });

    test('creates a wallet when the user has none', () async {
      final user = FakePrivyUser(
        wallets: [],
        createWallet: () async => Success(wallet),
      );

      final repository = PrivyWalletRepository(getUser: () async => user);

      final result = await repository.getOrCreateEthereumWallet();

      expect(result, isA<Success<EmbeddedEthereumWallet>>());
      expect(user.createWalletCallCount, 1);

      result.fold(
        onSuccess: (value) => expect(value, same(wallet)),
        onFailure: (_) => fail('Expected wallet creation to succeed'),
      );
    });

    test('returns a failure when no authenticated user exists', () async {
      final repository = PrivyWalletRepository(getUser: () async => null);

      final result = await repository.getOrCreateEthereumWallet();

      expect(result, isA<Failure<EmbeddedEthereumWallet>>());
    });
  });
}
