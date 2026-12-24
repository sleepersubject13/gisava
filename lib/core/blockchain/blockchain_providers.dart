import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'gisava_abi.dart';
import 'network_config.dart';
import 'transaction_executor.dart';
import 'web3_client_provider.dart';

final gisavaAbiProvider = FutureProvider<GisavaContractAbi>((ref) {
  return GisavaContractAbi.loadFromBundle();
});

final transactionExecutorProvider = Provider<BlockchainTransactionExecutor>((
  ref,
) {
  final client = ref.watch(web3ClientProvider);
  final config = ref.watch(blockchainConfigProvider);
  return BlockchainTransactionExecutor(client: client, config: config);
});
