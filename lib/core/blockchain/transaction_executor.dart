import 'dart:convert';
import 'dart:typed_data';

import 'package:privy_flutter/privy_flutter.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

import 'blockchain_error.dart';
import 'network_config.dart';

/// Abstracts signing an Ethereum transaction payload so Privy's embedded wallet
/// remains isolated from transaction construction and RPC broadcasting.
abstract interface class EthereumTransactionSigner {
  Future<Uint8List> signTransaction(Map<String, dynamic> transactionPayload);
}

class PrivyEthereumTransactionSigner implements EthereumTransactionSigner {
  PrivyEthereumTransactionSigner({required this.wallet});

  final EmbeddedEthereumWallet wallet;

  @override
  Future<Uint8List> signTransaction(
    Map<String, dynamic> transactionPayload,
  ) async {
    final request = EthereumRpcRequest.ethSignTransaction(
      jsonEncode(transactionPayload),
    );
    final result = await wallet.provider.request(request);

    return switch (result) {
      Success<EthereumRpcResponse>(:final value) => _decodeSignedHex(
        value.data,
      ),
      Failure<EthereumRpcResponse>(:final error) =>
        throw BlockchainFailure.fromError(error),
    };
  }

  static Uint8List _decodeSignedHex(String rawHex) {
    final normalized = rawHex.trim();
    if (!normalized.startsWith('0x') || normalized.length <= 2) {
      throw const BlockchainFailure(
        kind: BlockchainFailureKind.unexpected,
        userMessage: 'Wallet returned an invalid signed transaction.',
      );
    }
    return hexToBytes(normalized);
  }
}

class PreparedTransaction {
  const PreparedTransaction({
    required this.from,
    required this.to,
    required this.valueWei,
    required this.data,
    required this.chainId,
    required this.nonce,
    required this.gasLimit,
    required this.maxFeePerGas,
    required this.maxPriorityFeePerGas,
  });

  final EthereumAddress from;
  final EthereumAddress to;
  final BigInt valueWei;
  final Uint8List data;
  final int chainId;
  final int nonce;
  final BigInt gasLimit;
  final BigInt maxFeePerGas;
  final BigInt maxPriorityFeePerGas;

  BigInt get estimatedMaxFeeWei => gasLimit * maxFeePerGas;

  Map<String, dynamic> toRpcJson() {
    return {
      'from': from.with0x,
      'to': to.with0x,
      'value': _toHex(valueWei),
      'data': bytesToHex(data, include0x: true, padToEvenLength: true),
      'chainId': _toHex(BigInt.from(chainId)),
      'nonce': _toHex(BigInt.from(nonce)),
      'gasLimit': _toHex(gasLimit),
      'maxPriorityFeePerGas': _toHex(maxPriorityFeePerGas),
      'maxFeePerGas': _toHex(maxFeePerGas),
    };
  }

  static String _toHex(BigInt value) => '0x${value.toRadixString(16)}';
}

enum ConfirmationOutcome { confirmed, reverted, uncertainTimeout }

class TransactionConfirmationResult {
  const TransactionConfirmationResult({
    required this.outcome,
    required this.txHash,
    this.receipt,
    this.actualFeeWei,
  });

  final ConfirmationOutcome outcome;
  final String txHash;
  final TransactionReceipt? receipt;
  final BigInt? actualFeeWei;
}

/// Coordinates network validation, gas estimation, transaction preparation,
/// signing, broadcasting, and receipt polling.
class BlockchainTransactionExecutor {
  BlockchainTransactionExecutor({required this.client, required this.config});

  final Web3Client client;
  final BlockchainConfig config;

  Future<void> ensureExpectedNetwork() async {
    final activeChainId = await client.getChainId();
    if (activeChainId.toInt() != config.chainId) {
      throw BlockchainFailure(
        kind: BlockchainFailureKind.wrongNetwork,
        userMessage:
            'Connected network (${activeChainId.toInt()}) does not match ${config.networkName} (${config.chainId}).',
      );
    }
  }

  Future<BigInt> estimateFeeOnly({
    required EthereumAddress from,
    required EthereumAddress to,
    required BigInt valueWei,
    required Uint8List data,
  }) async {
    final gasLimit = await _estimateGasWithBuffer(
      from: from,
      to: to,
      valueWei: valueWei,
      data: data,
    );
    final gasPrice = await client.getGasPrice();
    return gasLimit * gasPrice.getInWei;
  }

  Future<PreparedTransaction> prepareTransaction({
    required EthereumAddress from,
    required EthereumAddress to,
    required BigInt valueWei,
    required Uint8List data,
  }) async {
    await ensureExpectedNetwork();

    final results = await Future.wait([
      client.getTransactionCount(from, atBlock: const BlockNum.pending()),
      _estimateGasWithBuffer(
        from: from,
        to: to,
        valueWei: valueWei,
        data: data,
      ),
      client.getGasPrice(),
      client.getBalance(from),
    ]);

    final nonce = results[0] as int;
    final gasLimit = results[1] as BigInt;
    final gasPrice = (results[2] as EtherAmount).getInWei;
    final nativeBalance = (results[3] as EtherAmount).getInWei;

    final priorityFee = gasPrice > BigInt.from(1000000)
        ? BigInt.from(1000000)
        : gasPrice;
    final maxFee = gasPrice * BigInt.from(2) + priorityFee;
    final requiredEth = valueWei + (gasLimit * maxFee);

    if (nativeBalance < requiredEth) {
      throw const BlockchainFailure(
        kind: BlockchainFailureKind.insufficientGas,
        userMessage: 'You need a little ETH to cover the network fee.',
      );
    }

    return PreparedTransaction(
      from: from,
      to: to,
      valueWei: valueWei,
      data: data,
      chainId: config.chainId,
      nonce: nonce,
      gasLimit: gasLimit,
      maxFeePerGas: maxFee,
      maxPriorityFeePerGas: priorityFee,
    );
  }

  Future<String> signAndBroadcast({
    required PreparedTransaction transaction,
    required EthereumTransactionSigner signer,
  }) async {
    final signedBytes = await signer.signTransaction(transaction.toRpcJson());
    return client.sendRawTransaction(signedBytes);
  }

  Future<TransactionConfirmationResult> awaitConfirmation(
    String txHash, {
    int maxPolls = 30,
    Duration pollInterval = const Duration(seconds: 2),
  }) async {
    for (var attempt = 0; attempt < maxPolls; attempt++) {
      try {
        final receipt = await client.getTransactionReceipt(txHash);
        if (receipt != null) {
          final fee =
              receipt.gasUsed != null && receipt.effectiveGasPrice != null
              ? receipt.gasUsed! * receipt.effectiveGasPrice!.getInWei
              : null;
          final succeeded = receipt.status ?? true;
          return TransactionConfirmationResult(
            outcome: succeeded
                ? ConfirmationOutcome.confirmed
                : ConfirmationOutcome.reverted,
            txHash: txHash,
            receipt: receipt,
            actualFeeWei: fee,
          );
        }
      } catch (_) {
        // Transient RPC polling errors should not mark an in-flight tx failed.
      }
      if (attempt < maxPolls - 1) {
        await Future<void>.delayed(pollInterval);
      }
    }

    return TransactionConfirmationResult(
      outcome: ConfirmationOutcome.uncertainTimeout,
      txHash: txHash,
    );
  }

  Future<BigInt> _estimateGasWithBuffer({
    required EthereumAddress from,
    required EthereumAddress to,
    required BigInt valueWei,
    required Uint8List data,
  }) async {
    final estimated = await client.estimateGas(
      sender: from,
      to: to,
      value: EtherAmount.inWei(valueWei),
      data: data,
    );
    // Add 20% headroom to avoid out-of-gas reverts if base fee or storage shifts.
    return (estimated * BigInt.from(120)) ~/ BigInt.from(100);
  }
}
