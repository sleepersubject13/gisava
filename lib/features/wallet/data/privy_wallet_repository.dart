import 'package:gisava/features/wallet/domain/wallet_repository.dart';
import 'package:privy_flutter/privy_flutter.dart';

class PrivyWalletRepository implements WalletRepository {
  PrivyWalletRepository({required this._getUser});

  final Future<PrivyUser?> Function() _getUser;

  @override
  Future<Result<EmbeddedEthereumWallet>> getOrCreateEthereumWallet() async {
    final user = await _getUser();

    if (user == null) {
      return const Failure(PrivyException('No authenticated user found.'));
    }

    final existingWallets = user.embeddedEthereumWallets;

    if (existingWallets.isNotEmpty) {
      return Success(existingWallets.first);
    }

    return user.createEthereumWallet();
  }
}
