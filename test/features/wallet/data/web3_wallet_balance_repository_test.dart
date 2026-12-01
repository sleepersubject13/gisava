import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web3dart/web3dart.dart';

import 'package:gisava/features/wallet/data/web3_wallet_balance_repository.dart';

void main() {
  group('Web3WalletBalanceRepository', () {
    test('returns the native balance in wei', () async {
      final mockHttpClient = MockClient((request) async {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;

        expect(payload['method'], 'eth_getBalance');

        return http.Response(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': payload['id'],
            'result': '0xde0b6b3a7640000',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final web3Client = Web3Client('https://sepolia.base.org', mockHttpClient);
      addTearDown(web3Client.dispose);

      final repository = Web3WalletBalanceRepository(client: web3Client);

      final balance = await repository.getNativeBalance(
        '0x1234567890123456789012345678901234567890',
      );

      expect(balance, BigInt.from(1000000000000000000));
    });

    test('returns zero when the wallet has no native balance', () async {
      final mockHttpClient = MockClient((request) async {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;

        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': payload['id'], 'result': '0x0'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final web3Client = Web3Client('https://sepolia.base.org', mockHttpClient);
      addTearDown(web3Client.dispose);

      final repository = Web3WalletBalanceRepository(client: web3Client);

      final balance = await repository.getNativeBalance(
        '0x1234567890123456789012345678901234567890',
      );

      expect(balance, BigInt.zero);
    });

    test('throws an error for an invalid wallet address', () async {
      final mockHttpClient = MockClient((request) async {
        fail('No RPC request should be made for an invalid address.');
      });

      final web3Client = Web3Client('https://sepolia.base.org', mockHttpClient);
      addTearDown(web3Client.dispose);

      final repository = Web3WalletBalanceRepository(client: web3Client);

      expect(
        () => repository.getNativeBalance('invalid-address'),
        throwsArgumentError,
      );
    });
  });
}
