import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/blockchain/network_config.dart';

void main() {
  group('BlockchainConfig', () {
    test('defaults to Base Sepolia with mainnet disabled', () {
      final config = BlockchainConfig.fromEnvironment(envOverride: const {});

      expect(config.chainId, 84532);
      expect(config.isTestnet, isTrue);
      expect(config.mainnetEnabled, isFalse);
      expect(config.hasContractAddress, isFalse);
      expect(config.tokens.length, 1);
      expect(config.tokens.first.symbol, 'ETH');
      expect(config.tokens.first.decimals, 18);
    });

    test('accepts valid contract and USDC addresses from environment', () {
      final config = BlockchainConfig.fromEnvironment(
        envOverride: const {
          'GISAVA_CONTRACT_ADDRESS':
              '0x1111111111111111111111111111111111111111',
          'GISAVA_USDC_ADDRESS': '0x2222222222222222222222222222222222222222',
          'GISAVA_USDC_DECIMALS': '6',
        },
      );

      expect(config.hasContractAddress, isTrue);
      expect(config.configurationError, isNull);
      expect(config.tokens.length, 2);
      expect(config.tokens[1].symbol, 'USDC');
      expect(config.tokens[1].decimals, 6);
    });

    test('flags invalid contract address cleanly without crashing', () {
      final config = BlockchainConfig.fromEnvironment(
        envOverride: const {'GISAVA_CONTRACT_ADDRESS': 'not-an-address'},
      );

      expect(config.hasContractAddress, isFalse);
      expect(config.configurationError, isNotNull);
    });
  });
}
