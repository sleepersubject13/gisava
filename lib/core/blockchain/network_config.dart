import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wallet/wallet.dart';

abstract final class NetworkConfig {
  static const String baseSepoliaRpcUrl = 'https://sepolia.base.org';

  static const int baseSepoliaChainId = 84532;

  static const String baseSepoliaExplorerUrl =
      'https://sepolia-explorer.base.org';

  static const String baseMainnetRpcUrl = 'https://mainnet.base.org';

  static const int baseMainnetChainId = 8453;

  static const String baseMainnetExplorerUrl = 'https://basescan.org';
}

enum GisavaEnvironment { developmentBaseSepolia }

class ConfiguredToken {
  const ConfiguredToken({
    required this.symbol,
    required this.name,
    required this.decimals,
    required this.isNative,
    this.contractAddressHex,
  });

  final String symbol;
  final String name;
  final int decimals;
  final bool isNative;
  final String? contractAddressHex;

  String get id => isNative ? 'native-eth' : contractAddressHex!.toLowerCase();

  EthereumAddress? get ethereumAddress => contractAddressHex == null
      ? null
      : EthereumAddress.fromHex(contractAddressHex!);
}

class BlockchainConfig {
  const BlockchainConfig({
    required this.environment,
    required this.networkName,
    required this.chainId,
    required this.rpcUrl,
    required this.explorerUrl,
    required this.isTestnet,
    required this.mainnetEnabled,
    required this.tokens,
    this.gisavaContractAddressHex,
    this.configurationError,
  });

  final GisavaEnvironment environment;
  final String networkName;
  final int chainId;
  final String rpcUrl;
  final String explorerUrl;
  final bool isTestnet;
  final bool mainnetEnabled;
  final List<ConfiguredToken> tokens;
  final String? gisavaContractAddressHex;
  final String? configurationError;

  bool get hasContractAddress =>
      gisavaContractAddressHex != null && configurationError == null;

  EthereumAddress? get gisavaContractAddress => gisavaContractAddressHex == null
      ? null
      : EthereumAddress.fromHex(gisavaContractAddressHex!);

  String transactionUrl(String txHash) => '$explorerUrl/tx/$txHash';

  String addressUrl(String address) => '$explorerUrl/address/$address';

  factory BlockchainConfig.fromEnvironment({Map<String, String>? envOverride}) {
    final env = envOverride ?? _safeDotEnvMap();
    final rawContract = (env['GISAVA_CONTRACT_ADDRESS'] ?? '').trim();
    final rawUsdc = (env['GISAVA_USDC_ADDRESS'] ?? '').trim();
    final rawUsdcDecimals = (env['GISAVA_USDC_DECIMALS'] ?? '6').trim();

    String? contractAddress;
    String? configError;

    if (rawContract.isNotEmpty) {
      if (_isValidAddress(rawContract)) {
        contractAddress = EthereumAddress.fromHex(rawContract).with0x;
      } else {
        configError = 'GISAVA_CONTRACT_ADDRESS in .env.local is not a valid Ethereum address.';
      }
    }

    final tokens = <ConfiguredToken>[
      const ConfiguredToken(
        symbol: 'ETH',
        name: 'Ether',
        decimals: 18,
        isNative: true,
      ),
    ];

    if (rawUsdc.isNotEmpty) {
      if (_isValidAddress(rawUsdc)) {
        final decimals = int.tryParse(rawUsdcDecimals) ?? 6;
        tokens.add(
          ConfiguredToken(
            symbol: 'USDC',
            name: 'USD Coin',
            decimals: decimals.clamp(0, 18),
            isNative: false,
            contractAddressHex: EthereumAddress.fromHex(rawUsdc).with0x,
          ),
        );
      } else {
        configError ??= 'GISAVA_USDC_ADDRESS in .env.local is not a valid Ethereum address.';
      }
    }

    return BlockchainConfig(
      environment: GisavaEnvironment.developmentBaseSepolia,
      networkName: 'Base Sepolia',
      chainId: NetworkConfig.baseSepoliaChainId,
      rpcUrl: NetworkConfig.baseSepoliaRpcUrl,
      explorerUrl: NetworkConfig.baseSepoliaExplorerUrl,
      isTestnet: true,
      mainnetEnabled: false,
      tokens: List.unmodifiable(tokens),
      gisavaContractAddressHex: contractAddress,
      configurationError: configError,
    );
  }

  static Map<String, String> _safeDotEnvMap() {
    try {
      return dotenv.env;
    } catch (_) {
      return const {};
    }
  }

  static bool _isValidAddress(String value) {
    try {
      EthereumAddress.fromHex(value);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final blockchainConfigProvider = Provider<BlockchainConfig>((ref) {
  return BlockchainConfig.fromEnvironment();
});
