import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/wallet/data/web3_wallet_balance_repository_provider.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

final walletBalanceControllerProvider =
    AsyncNotifierProvider<WalletBalanceController, BigInt>(
      WalletBalanceController.new,
    );

class WalletBalanceController extends AsyncNotifier<BigInt> {
  @override
  Future<BigInt> build() async {
    final repository = ref.watch(walletBalanceRepositoryProvider);

    final wallet = await ref.watch(walletControllerProvider.future);

    return repository.getNativeBalance(wallet.address);
  }
}
