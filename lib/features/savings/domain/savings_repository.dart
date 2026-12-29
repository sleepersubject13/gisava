import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';

typedef TransactionProgressCallback = void Function(TransactionFlowState state);

abstract interface class SavingsRepository {
  Future<SavingsOverview> fetchOverview(String walletAddress);

  Future<BigInt?> estimateDepositFee(DepositRequest request);

  Future<BigInt?> estimateWithdrawFee(WithdrawalRequest request);

  Future<void> deposit({
    required DepositRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  });

  Future<void> withdraw({
    required WithdrawalRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  });
}
