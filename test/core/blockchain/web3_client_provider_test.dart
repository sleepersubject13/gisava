import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gisava/core/blockchain/web3_client_provider.dart';

void main() {
  group('Web3ClientProvider', () {
    test('retrieves the chain ID through JSON-RPC', () async {
      final mockHttpClient = MockClient((request) async {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;

        expect(payload['method'], 'eth_chainId');

        return http.Response(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': payload['id'],
            'result': '0x14a34',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final container = ProviderContainer(
        overrides: [httpClientProvider.overrideWithValue(mockHttpClient)],
      );
      addTearDown(container.dispose);

      final client = container.read(web3ClientProvider);

      final chainId = await client.getChainId();

      expect(chainId, BigInt.from(84532));
    });
  });
}
