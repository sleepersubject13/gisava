import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/web3_client_provider.dart';
import 'package:gisava/features/wallet/domain/wallet_balance_repository.dart';

import 'web3_wallet_balance_repository.dart';

final walletBalanceRepositoryProvider = Provider<WalletBalanceRepository>((
  ref,
) {
  final client = ref.watch(web3ClientProvider);

  return Web3WalletBalanceRepository(client: client);
});
