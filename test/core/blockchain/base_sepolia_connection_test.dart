import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gisava/core/blockchain/web3_client_provider.dart';

void main() {
  test('connects to Base Sepolia and retrieves the chain ID', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final client = container.read(web3ClientProvider);

    final chainId = await client.getChainId();

    expect(chainId, BigInt.from(84532));
  }, timeout: const Timeout(Duration(seconds: 30)));
}
