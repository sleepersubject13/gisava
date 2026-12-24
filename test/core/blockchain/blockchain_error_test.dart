import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/blockchain/blockchain_error.dart';
import 'package:privy_flutter/privy_flutter.dart';

void main() {
  group('BlockchainFailure', () {
    test('maps Gisava Solidity custom error selectors to plain language', () {
      expect(
        BlockchainFailure.fromError('execution reverted: 0x1e9acf17').kind,
        BlockchainFailureKind.insufficientBalance,
      );
      expect(
        BlockchainFailure.fromError('execution reverted: 0xd93c0665').kind,
        BlockchainFailureKind.contractPaused,
      );
      expect(
        BlockchainFailure.fromError('execution reverted: 0x3dd1b305').kind,
        BlockchainFailureKind.tokenNotSupported,
      );
      expect(
        BlockchainFailure.fromError('execution reverted: 0x1f2a2005').kind,
        BlockchainFailureKind.zeroAmount,
      );
    });

    test('maps Privy cancellation to userRejected', () {
      final failure = BlockchainFailure.fromError(
        const PrivyException('User cancelled transaction'),
      );
      expect(failure.kind, BlockchainFailureKind.userRejected);
    });

    test('maps gas exhaustion to friendly ETH fee message', () {
      final failure = BlockchainFailure.fromError(
        'insufficient funds for gas * price + value',
      );
      expect(failure.kind, BlockchainFailureKind.insufficientGas);
      expect(failure.userMessage, contains('ETH'));
    });
  });
}
