import 'package:gisava/features/wallet/domain/wallet_balance_repository.dart';
import 'package:web3dart/web3dart.dart';

import 'package:wallet/wallet.dart';

class Web3WalletBalanceRepository implements WalletBalanceRepository {
  Web3WalletBalanceRepository({required this._client});

  final Web3Client _client;

  @override
  Future<BigInt> getNativeBalance(String walletAddress) async {
    final address = EthereumAddress.fromHex(walletAddress);

    final balance = await _client.getBalance(address);

    return balance.getInWei;
  }
}
