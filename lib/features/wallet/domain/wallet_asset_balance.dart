import 'package:gisava/core/blockchain/network_config.dart';

class WalletAssetBalance {
  WalletAssetBalance({
    required this.token,
    required this.balance,
    BigInt? allowanceToContract,
  }) : allowanceToContract = allowanceToContract ?? BigInt.zero;

  final ConfiguredToken token;
  final BigInt balance;
  final BigInt allowanceToContract;
}
