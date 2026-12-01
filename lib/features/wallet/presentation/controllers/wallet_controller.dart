import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/wallet/data/privy_wallet_repository_provider.dart';
import 'package:privy_flutter/privy_flutter.dart';

class WalletController extends AsyncNotifier<EmbeddedEthereumWallet> {
  @override
  Future<EmbeddedEthereumWallet> build() async {
    final repository = ref.watch(walletRepositoryProvider);
    final result = await repository.getOrCreateEthereumWallet();

    return switch (result) {
      Success<EmbeddedEthereumWallet>(:final value) => value,
      Failure<EmbeddedEthereumWallet>(:final error) => throw error,
    };
  }
}

final walletControllerProvider =
    AsyncNotifierProvider<WalletController, EmbeddedEthereumWallet>(
      WalletController.new,
    );
