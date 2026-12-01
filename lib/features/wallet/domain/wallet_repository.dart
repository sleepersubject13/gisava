import 'package:privy_flutter/privy_flutter.dart';

abstract interface class WalletRepository {
  Future<Result<EmbeddedEthereumWallet>> getOrCreateEthereumWallet();
}
