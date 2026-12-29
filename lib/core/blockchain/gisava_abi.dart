import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

/// Loads and caches the compiled GISAVA smart contract ABI from
/// `assets/contracts/gisava.json` alongside standard ERC-20 ABI definitions.
class GisavaContractAbi {
  const GisavaContractAbi._({required this.gisavaAbi, required this.erc20Abi});

  static const String assetPath = 'assets/contracts/gisava.json';

  final ContractAbi gisavaAbi;
  final ContractAbi erc20Abi;

  static Future<GisavaContractAbi> loadFromBundle() async {
    final raw = await rootBundle.loadString(assetPath);
    return GisavaContractAbi.parseJson(raw);
  }

  factory GisavaContractAbi.parseJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    final abiList = switch (decoded) {
      {'abi': final List<dynamic> list} => list,
      final List<dynamic> list => list,
      _ => throw const FormatException('Invalid GISAVA ABI JSON format.'),
    };

    final gisavaAbi = ContractAbi.fromJson(jsonEncode(abiList), 'Gisava');
    final erc20Abi = ContractAbi.fromJson(_erc20AbiJson, 'ERC20');
    return GisavaContractAbi._(gisavaAbi: gisavaAbi, erc20Abi: erc20Abi);
  }

  DeployedContract bindGisava(EthereumAddress address) {
    return DeployedContract(gisavaAbi, address);
  }

  DeployedContract bindErc20(EthereumAddress address) {
    return DeployedContract(erc20Abi, address);
  }

  Uint8List encodeDepositNative(DeployedContract contract) {
    return contract.function('depositNative').encodeCall(const []);
  }

  Uint8List encodeWithdrawNative(DeployedContract contract, BigInt amount) {
    return contract.function('withdrawNative').encodeCall([amount]);
  }

  Uint8List encodeDepositToken(
    DeployedContract contract,
    EthereumAddress token,
    BigInt amount,
  ) {
    return contract.function('depositToken').encodeCall([token, amount]);
  }

  Uint8List encodeWithdrawToken(
    DeployedContract contract,
    EthereumAddress token,
    BigInt amount,
  ) {
    return contract.function('withdrawToken').encodeCall([token, amount]);
  }

  Uint8List encodeErc20Approve(
    DeployedContract erc20Contract,
    EthereumAddress spender,
    BigInt amount,
  ) {
    return erc20Contract.function('approve').encodeCall([spender, amount]);
  }

  /// Decodes a `Deposited` or `Withdrawn` event from [receipt] if present.
  GisavaContractEvent? decodeFirstSavingsEvent(
    DeployedContract contract,
    TransactionReceipt receipt,
  ) {
    final depositedEvent = contract.event('Deposited');
    final withdrawnEvent = contract.event('Withdrawn');

    for (final log in receipt.logs) {
      final topics = log.topics;
      if (topics == null || topics.isEmpty) continue;

      final topic0 = topics.first;
      if (topic0 == _eventTopicHex(depositedEvent)) {
        final decoded = depositedEvent.decodeResults(topics, log.data ?? '0x');
        return GisavaContractEvent(
          isDeposit: true,
          user: decoded[0] as EthereumAddress,
          token: decoded[1] as EthereumAddress,
          amount: decoded[2] as BigInt,
        );
      }

      if (topic0 == _eventTopicHex(withdrawnEvent)) {
        final decoded = withdrawnEvent.decodeResults(topics, log.data ?? '0x');
        return GisavaContractEvent(
          isDeposit: false,
          user: decoded[0] as EthereumAddress,
          token: decoded[1] as EthereumAddress,
          amount: decoded[2] as BigInt,
        );
      }
    }

    return null;
  }

  static String _eventTopicHex(ContractEvent event) {
    return bytesToHex(event.signature, include0x: true, padToEvenLength: true);
  }
}

class GisavaContractEvent {
  const GisavaContractEvent({
    required this.isDeposit,
    required this.user,
    required this.token,
    required this.amount,
  });

  final bool isDeposit;
  final EthereumAddress user;
  final EthereumAddress token;
  final BigInt amount;
}

const String _erc20AbiJson = '''
[
  {
    "type": "function",
    "name": "balanceOf",
    "stateMutability": "view",
    "inputs": [{"name": "account", "type": "address"}],
    "outputs": [{"name": "", "type": "uint256"}]
  },
  {
    "type": "function",
    "name": "allowance",
    "stateMutability": "view",
    "inputs": [
      {"name": "owner", "type": "address"},
      {"name": "spender", "type": "address"}
    ],
    "outputs": [{"name": "", "type": "uint256"}]
  },
  {
    "type": "function",
    "name": "approve",
    "stateMutability": "nonpayable",
    "inputs": [
      {"name": "spender", "type": "address"},
      {"name": "value", "type": "uint256"}
    ],
    "outputs": [{"name": "", "type": "bool"}]
  },
  {
    "type": "function",
    "name": "decimals",
    "stateMutability": "view",
    "inputs": [],
    "outputs": [{"name": "", "type": "uint8"}]
  },
  {
    "type": "function",
    "name": "symbol",
    "stateMutability": "view",
    "inputs": [],
    "outputs": [{"name": "", "type": "string"}]
  }
]
''';
