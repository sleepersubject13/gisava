import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import 'network_config.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();

  ref.onDispose(client.close);

  return client;
});

final web3ClientProvider = Provider<Web3Client>((ref) {
  final httpClient = ref.watch(httpClientProvider);

  return Web3Client(NetworkConfig.baseSepoliaRpcUrl, httpClient);
});
