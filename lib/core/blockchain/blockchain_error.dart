import 'dart:async';
import 'dart:io';

import 'package:privy_flutter/privy_flutter.dart';

enum BlockchainFailureKind {
  contractNotConfigured,
  wrongNetwork,
  networkUnavailable,
  insufficientGas,
  insufficientBalance,
  tokenNotSupported,
  contractPaused,
  zeroAmount,
  userRejected,
  transactionReverted,
  confirmationUncertain,
  unexpected,
}

class BlockchainFailure implements Exception {
  const BlockchainFailure({
    required this.kind,
    required this.userMessage,
    this.technicalDetail,
  });

  final BlockchainFailureKind kind;
  final String userMessage;
  final String? technicalDetail;

  @override
  String toString() => userMessage;

  factory BlockchainFailure.fromError(Object error) {
    if (error is BlockchainFailure) return error;

    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (error is PrivyException) {
      if (lower.contains('cancel') ||
          lower.contains('reject') ||
          lower.contains('denied')) {
        return BlockchainFailure(
          kind: BlockchainFailureKind.userRejected,
          userMessage: 'Authorization was cancelled. Nothing was submitted.',
          technicalDetail: error.message,
        );
      }
      return BlockchainFailure(
        kind: BlockchainFailureKind.unexpected,
        userMessage:
            'We could not authorize this transaction with your wallet.',
        technicalDetail: error.message,
      );
    }

    if (error is SocketException ||
        error is TimeoutException ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('timed out')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.networkUnavailable,
        userMessage: 'We could not reach the Base Sepolia network. Check your connection and try again.',
        technicalDetail: raw,
      );
    }

    // Match known Solidity custom error selectors or revert messages from Gisava.sol
    if (lower.contains('0x1e9acf17') || lower.contains('insufficientbalance')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.insufficientBalance,
        userMessage: 'Your balance is lower than the requested amount.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('0xd93c0665') || lower.contains('enforcedpause')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.contractPaused,
        userMessage: 'New deposits are temporarily paused on the contract. Withdrawals remain open.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('0x3dd1b305') || lower.contains('tokennotsupported')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.tokenNotSupported,
        userMessage: 'This token is not currently enabled for new deposits.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('0x1f2a2005') ||
        lower.contains('0xb0fc50cc') ||
        lower.contains('zeroamount') ||
        lower.contains('zeroreceived')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.zeroAmount,
        userMessage: 'Enter an amount greater than zero.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('insufficient funds for gas') ||
        lower.contains('insufficient funds for intrinsic transaction cost')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.insufficientGas,
        userMessage: 'You need a little ETH to cover the network fee.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('user rejected') ||
        lower.contains('user denied') ||
        lower.contains('cancelled')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.userRejected,
        userMessage: 'Authorization was cancelled. Nothing was submitted.',
        technicalDetail: raw,
      );
    }

    if (lower.contains('execution reverted') || lower.contains('revert')) {
      return BlockchainFailure(
        kind: BlockchainFailureKind.transactionReverted,
        userMessage: 'The contract rejected this transaction. Please check your balances and try again.',
        technicalDetail: raw,
      );
    }

    return BlockchainFailure(
      kind: BlockchainFailureKind.unexpected,
      userMessage: 'We could not complete the transaction. Please check the details and try again.',
      technicalDetail: raw,
    );
  }
}
