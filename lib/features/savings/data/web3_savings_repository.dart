import 'package:gisava/core/blockchain/blockchain_error.dart';
import 'package:gisava/core/blockchain/gisava_abi.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/domain/savings_repository.dart';
import 'package:gisava/features/transactions/domain/activity_record.dart';
import 'package:gisava/features/transactions/domain/activity_repository.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

/// Live Base Sepolia savings repository powered by the compiled Gisava ABI,
/// Web3Client JSON-RPC calls, and Privy embedded-wallet transaction signing.
class Web3SavingsRepository implements SavingsRepository {
  Web3SavingsRepository({
    required this.client,
    required this.config,
    required this.loadAbi,
    required this.executor,
    required this.activityRepository,
  });

  final Web3Client client;
  final BlockchainConfig config;
  final Future<GisavaContractAbi> Function() loadAbi;
  final BlockchainTransactionExecutor executor;
  final ActivityRepository activityRepository;

  @override
  Future<SavingsOverview> fetchOverview(String walletAddress) async {
    final userAddress = EthereumAddress.fromHex(walletAddress);
    await executor.ensureExpectedNetwork();

    final nativeWalletBalance = (await client.getBalance(userAddress)).getInWei;

    if (!config.hasContractAddress) {
      return SavingsOverview(
        walletAddress: walletAddress,
        assets: [
          SavingsAssetBalance(
            token: config.tokens.first,
            savedBalance: BigInt.zero,
            walletBalance: nativeWalletBalance,
            isSupportedForDeposit: false,
          ),
        ],
        isContractConfigured: false,
        isContractPaused: false,
        networkName: config.networkName,
        chainId: config.chainId,
        fetchedAt: DateTime.now(),
        configurationError: config.configurationError,
      );
    }

    final abi = await loadAbi();
    final contractAddress = config.gisavaContractAddress!;
    final contract = abi.bindGisava(contractAddress);

    final pausedFuture = client.call(
      sender: userAddress,
      contract: contract,
      function: contract.function('paused'),
      params: const [],
    );
    final nativeSavedFuture = client.call(
      sender: userAddress,
      contract: contract,
      function: contract.function('nativeBalances'),
      params: [userAddress],
    );

    final pausedResult = await pausedFuture;
    final nativeSavedResult = await nativeSavedFuture;

    final isPaused = pausedResult.first as bool;
    final nativeSaved = nativeSavedResult.first as BigInt;

    final assetBalances = <SavingsAssetBalance>[
      SavingsAssetBalance(
        token: config.tokens.first,
        savedBalance: nativeSaved,
        walletBalance: nativeWalletBalance,
        isSupportedForDeposit: !isPaused,
      ),
    ];

    for (final token in config.tokens.where((t) => !t.isNative)) {
      final tokenAddr = token.ethereumAddress!;
      final erc20 = abi.bindErc20(tokenAddr);

      final results = await Future.wait([
        client.call(
          sender: userAddress,
          contract: contract,
          function: contract.function('tokenBalances'),
          params: [userAddress, tokenAddr],
        ),
        client.call(
          sender: userAddress,
          contract: contract,
          function: contract.function('supportedTokens'),
          params: [tokenAddr],
        ),
        client.call(
          sender: userAddress,
          contract: erc20,
          function: erc20.function('balanceOf'),
          params: [userAddress],
        ),
        client.call(
          sender: userAddress,
          contract: erc20,
          function: erc20.function('allowance'),
          params: [userAddress, contractAddress],
        ),
      ]);

      assetBalances.add(
        SavingsAssetBalance(
          token: token,
          savedBalance: results[0].first as BigInt,
          isSupportedForDeposit: (results[1].first as bool) && !isPaused,
          walletBalance: results[2].first as BigInt,
          allowance: results[3].first as BigInt,
        ),
      );
    }

    return SavingsOverview(
      walletAddress: walletAddress,
      assets: List.unmodifiable(assetBalances),
      isContractConfigured: true,
      isContractPaused: isPaused,
      contractAddress: contractAddress.with0x,
      networkName: config.networkName,
      chainId: config.chainId,
      fetchedAt: DateTime.now(),
    );
  }

  @override
  Future<BigInt?> estimateDepositFee(DepositRequest request) async {
    if (!config.hasContractAddress || request.amount <= BigInt.zero) {
      return null;
    }

    try {
      final abi = await loadAbi();
      final user = EthereumAddress.fromHex(request.walletAddress);
      final contractAddr = config.gisavaContractAddress!;
      final contract = abi.bindGisava(contractAddr);

      if (request.token.isNative) {
        return await executor.estimateFeeOnly(
          from: user,
          to: contractAddr,
          valueWei: request.amount,
          data: abi.encodeDepositNative(contract),
        );
      }

      final tokenAddr = request.token.ethereumAddress!;
      final erc20 = abi.bindErc20(tokenAddr);
      final allowanceResult = await client.call(
        sender: user,
        contract: erc20,
        function: erc20.function('allowance'),
        params: [user, contractAddr],
      );
      final allowance = allowanceResult.first as BigInt;

      if (allowance < request.amount) {
        return await executor.estimateFeeOnly(
          from: user,
          to: tokenAddr,
          valueWei: BigInt.zero,
          data: abi.encodeErc20Approve(erc20, contractAddr, request.amount),
        );
      }

      return await executor.estimateFeeOnly(
        from: user,
        to: contractAddr,
        valueWei: BigInt.zero,
        data: abi.encodeDepositToken(contract, tokenAddr, request.amount),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<BigInt?> estimateWithdrawFee(WithdrawalRequest request) async {
    if (!config.hasContractAddress || request.amount <= BigInt.zero) {
      return null;
    }

    try {
      final abi = await loadAbi();
      final user = EthereumAddress.fromHex(request.walletAddress);
      final contractAddr = config.gisavaContractAddress!;
      final contract = abi.bindGisava(contractAddr);

      final data = request.token.isNative
          ? abi.encodeWithdrawNative(contract, request.amount)
          : abi.encodeWithdrawToken(
              contract,
              request.token.ethereumAddress!,
              request.amount,
            );

      return await executor.estimateFeeOnly(
        from: user,
        to: contractAddr,
        valueWei: BigInt.zero,
        data: data,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deposit({
    required DepositRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {
    if (!config.hasContractAddress) {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.failedBeforeSubmission,
          message: 'The GISAVA savings contract address is not configured for this build.',
        ),
      );
      return;
    }

    if (request.amount <= BigInt.zero) {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.failedBeforeSubmission,
          message: 'Enter an amount greater than zero.',
        ),
      );
      return;
    }

    try {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.preparing,
          message: 'Checking network and preparing your deposit.',
        ),
      );

      final abi = await loadAbi();
      final user = EthereumAddress.fromHex(request.walletAddress);
      final contractAddr = config.gisavaContractAddress!;
      final contract = abi.bindGisava(contractAddr);

      String? approvalTxHash;

      if (!request.token.isNative) {
        final tokenAddr = request.token.ethereumAddress!;
        final erc20 = abi.bindErc20(tokenAddr);

        final allowanceRes = await client.call(
          sender: user,
          contract: erc20,
          function: erc20.function('allowance'),
          params: [user, contractAddr],
        );
        final currentAllowance = allowanceRes.first as BigInt;

        if (currentAllowance < request.amount) {
          onProgress(
            TransactionFlowState(
              step: TransactionLifecycleStep.approvalRequired,
              isApprovalStep: true,
              message:
                  'Approve ${request.token.symbol} spending for this exact deposit amount.',
            ),
          );

          final preparedApproval = await executor.prepareTransaction(
            from: user,
            to: tokenAddr,
            valueWei: BigInt.zero,
            data: abi.encodeErc20Approve(erc20, contractAddr, request.amount),
          );

          onProgress(
            TransactionFlowState(
              step: TransactionLifecycleStep.awaitingAuthorization,
              isApprovalStep: true,
              feeWei: preparedApproval.estimatedMaxFeeWei,
              message:
                  'Confirm the ${request.token.symbol} approval in your wallet.',
            ),
          );

          approvalTxHash = await executor.signAndBroadcast(
            transaction: preparedApproval,
            signer: signer,
          );

          final approvalRecordId =
              'approval-${DateTime.now().microsecondsSinceEpoch}';
          await activityRepository.upsertRecord(
            request.walletAddress,
            ActivityRecord(
              id: approvalRecordId,
              kind: ActivityKind.approval,
              status: ActivityStatus.pending,
              assetSymbol: request.token.symbol,
              decimals: request.token.decimals,
              amount: request.amount,
              timestamp: DateTime.now(),
              networkName: config.networkName,
              txHash: approvalTxHash,
              fromAddress: request.walletAddress,
              toAddress: tokenAddr.with0x,
            ),
          );

          onProgress(
            TransactionFlowState(
              step: TransactionLifecycleStep.approvalSubmitted,
              isApprovalStep: true,
              approvalTxHash: approvalTxHash,
              txHash: approvalTxHash,
              explorerUrl: config.transactionUrl(approvalTxHash),
              message: 'Approval submitted. Waiting for confirmation.',
            ),
          );

          final approvalReceipt = await executor.awaitConfirmation(
            approvalTxHash,
          );

          if (approvalReceipt.outcome == ConfirmationOutcome.reverted) {
            await activityRepository.upsertRecord(
              request.walletAddress,
              ActivityRecord(
                id: approvalRecordId,
                kind: ActivityKind.approval,
                status: ActivityStatus.reverted,
                assetSymbol: request.token.symbol,
                decimals: request.token.decimals,
                amount: request.amount,
                timestamp: DateTime.now(),
                networkName: config.networkName,
                txHash: approvalTxHash,
                fromAddress: request.walletAddress,
                toAddress: tokenAddr.with0x,
                feeWei: approvalReceipt.actualFeeWei,
              ),
            );
            onProgress(
              TransactionFlowState(
                step: TransactionLifecycleStep.reverted,
                isApprovalStep: true,
                approvalTxHash: approvalTxHash,
                txHash: approvalTxHash,
                explorerUrl: config.transactionUrl(approvalTxHash),
                feeWei: approvalReceipt.actualFeeWei,
                message: 'The token approval did not succeed on-chain.',
              ),
            );
            return;
          }

          if (approvalReceipt.outcome == ConfirmationOutcome.uncertainTimeout) {
            onProgress(
              TransactionFlowState(
                step: TransactionLifecycleStep.temporarilyUnableToVerify,
                isApprovalStep: true,
                approvalTxHash: approvalTxHash,
                txHash: approvalTxHash,
                explorerUrl: config.transactionUrl(approvalTxHash),
                message: 'Approval was submitted, but confirmation is taking longer than usual. Check Activity before retrying.',
              ),
            );
            return;
          }

          await activityRepository.upsertRecord(
            request.walletAddress,
            ActivityRecord(
              id: approvalRecordId,
              kind: ActivityKind.approval,
              status: ActivityStatus.confirmed,
              assetSymbol: request.token.symbol,
              decimals: request.token.decimals,
              amount: request.amount,
              timestamp: DateTime.now(),
              networkName: config.networkName,
              txHash: approvalTxHash,
              fromAddress: request.walletAddress,
              toAddress: tokenAddr.with0x,
              feeWei: approvalReceipt.actualFeeWei,
            ),
          );

          onProgress(
            TransactionFlowState(
              step: TransactionLifecycleStep.approvalConfirmed,
              isApprovalStep: true,
              approvalTxHash: approvalTxHash,
              explorerUrl: config.transactionUrl(approvalTxHash),
              message: 'Approval confirmed. Preparing your deposit.',
            ),
          );
        }
      }

      final depositCalldata = request.token.isNative
          ? abi.encodeDepositNative(contract)
          : abi.encodeDepositToken(
              contract,
              request.token.ethereumAddress!,
              request.amount,
            );
      final depositValue = request.token.isNative
          ? request.amount
          : BigInt.zero;

      final preparedDeposit = await executor.prepareTransaction(
        from: user,
        to: contractAddr,
        valueWei: depositValue,
        data: depositCalldata,
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.awaitingAuthorization,
          approvalTxHash: approvalTxHash,
          feeWei: preparedDeposit.estimatedMaxFeeWei,
          message: 'Confirm your ${request.token.symbol} deposit.',
        ),
      );

      final txHash = await executor.signAndBroadcast(
        transaction: preparedDeposit,
        signer: signer,
      );

      final recordId = 'deposit-${DateTime.now().microsecondsSinceEpoch}';
      final createdAt = DateTime.now();
      await activityRepository.upsertRecord(
        request.walletAddress,
        ActivityRecord(
          id: recordId,
          kind: ActivityKind.deposit,
          status: ActivityStatus.pending,
          assetSymbol: request.token.symbol,
          decimals: request.token.decimals,
          amount: request.amount,
          timestamp: createdAt,
          networkName: config.networkName,
          txHash: txHash,
          fromAddress: request.walletAddress,
          toAddress: contractAddr.with0x,
        ),
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.transactionSubmitted,
          txHash: txHash,
          approvalTxHash: approvalTxHash,
          explorerUrl: config.transactionUrl(txHash),
          message: 'Deposit submitted to ${config.networkName}.',
        ),
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.pendingConfirmation,
          txHash: txHash,
          approvalTxHash: approvalTxHash,
          explorerUrl: config.transactionUrl(txHash),
          message: 'Waiting for on-chain confirmation.',
        ),
      );

      final confirmation = await executor.awaitConfirmation(txHash);
      await _handleConfirmationResult(
        confirmation: confirmation,
        recordId: recordId,
        kind: ActivityKind.deposit,
        walletAddress: request.walletAddress,
        fromAddress: request.walletAddress,
        toAddress: contractAddr.with0x,
        token: request.token,
        amount: request.amount,
        timestamp: createdAt,
        approvalTxHash: approvalTxHash,
        successMessage: 'Your deposit is confirmed.',
        onProgress: onProgress,
      );
    } catch (error) {
      _emitError(error, onProgress);
    }
  }

  @override
  Future<void> withdraw({
    required WithdrawalRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {
    if (!config.hasContractAddress) {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.failedBeforeSubmission,
          message: 'The GISAVA savings contract address is not configured for this build.',
        ),
      );
      return;
    }

    if (request.amount <= BigInt.zero) {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.failedBeforeSubmission,
          message: 'Enter an amount greater than zero.',
        ),
      );
      return;
    }

    try {
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.preparing,
          message: 'Preparing your withdrawal.',
        ),
      );

      final abi = await loadAbi();
      final user = EthereumAddress.fromHex(request.walletAddress);
      final contractAddr = config.gisavaContractAddress!;
      final contract = abi.bindGisava(contractAddr);

      final calldata = request.token.isNative
          ? abi.encodeWithdrawNative(contract, request.amount)
          : abi.encodeWithdrawToken(
              contract,
              request.token.ethereumAddress!,
              request.amount,
            );

      final prepared = await executor.prepareTransaction(
        from: user,
        to: contractAddr,
        valueWei: BigInt.zero,
        data: calldata,
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.awaitingAuthorization,
          feeWei: prepared.estimatedMaxFeeWei,
          message: 'Confirm your ${request.token.symbol} withdrawal.',
        ),
      );

      final txHash = await executor.signAndBroadcast(
        transaction: prepared,
        signer: signer,
      );

      final recordId = 'withdraw-${DateTime.now().microsecondsSinceEpoch}';
      final createdAt = DateTime.now();
      await activityRepository.upsertRecord(
        request.walletAddress,
        ActivityRecord(
          id: recordId,
          kind: ActivityKind.withdrawal,
          status: ActivityStatus.pending,
          assetSymbol: request.token.symbol,
          decimals: request.token.decimals,
          amount: request.amount,
          timestamp: createdAt,
          networkName: config.networkName,
          txHash: txHash,
          fromAddress: contractAddr.with0x,
          toAddress: request.walletAddress,
        ),
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.transactionSubmitted,
          txHash: txHash,
          explorerUrl: config.transactionUrl(txHash),
          message: 'Withdrawal submitted to ${config.networkName}.',
        ),
      );

      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.pendingConfirmation,
          txHash: txHash,
          explorerUrl: config.transactionUrl(txHash),
          message: 'Waiting for on-chain confirmation.',
        ),
      );

      final confirmation = await executor.awaitConfirmation(txHash);
      await _handleConfirmationResult(
        confirmation: confirmation,
        recordId: recordId,
        kind: ActivityKind.withdrawal,
        walletAddress: request.walletAddress,
        fromAddress: contractAddr.with0x,
        toAddress: request.walletAddress,
        token: request.token,
        amount: request.amount,
        timestamp: createdAt,
        successMessage: 'Your money is back in your wallet.',
        onProgress: onProgress,
      );
    } catch (error) {
      _emitError(error, onProgress);
    }
  }

  Future<void> _handleConfirmationResult({
    required TransactionConfirmationResult confirmation,
    required String recordId,
    required ActivityKind kind,
    required String walletAddress,
    required String fromAddress,
    required String toAddress,
    required ConfiguredToken token,
    required BigInt amount,
    required DateTime timestamp,
    required String successMessage,
    required TransactionProgressCallback onProgress,
    String? approvalTxHash,
  }) async {
    final explorerUrl = config.transactionUrl(confirmation.txHash);

    switch (confirmation.outcome) {
      case ConfirmationOutcome.confirmed:
        await activityRepository.upsertRecord(
          walletAddress,
          ActivityRecord(
            id: recordId,
            kind: kind,
            status: ActivityStatus.confirmed,
            assetSymbol: token.symbol,
            decimals: token.decimals,
            amount: amount,
            timestamp: timestamp,
            networkName: config.networkName,
            txHash: confirmation.txHash,
            fromAddress: fromAddress,
            toAddress: toAddress,
            feeWei: confirmation.actualFeeWei,
          ),
        );
        onProgress(
          TransactionFlowState(
            step: TransactionLifecycleStep.confirmed,
            txHash: confirmation.txHash,
            approvalTxHash: approvalTxHash,
            explorerUrl: explorerUrl,
            feeWei: confirmation.actualFeeWei,
            message: successMessage,
          ),
        );
      case ConfirmationOutcome.reverted:
        await activityRepository.upsertRecord(
          walletAddress,
          ActivityRecord(
            id: recordId,
            kind: kind,
            status: ActivityStatus.reverted,
            assetSymbol: token.symbol,
            decimals: token.decimals,
            amount: amount,
            timestamp: timestamp,
            networkName: config.networkName,
            txHash: confirmation.txHash,
            fromAddress: fromAddress,
            toAddress: toAddress,
            feeWei: confirmation.actualFeeWei,
          ),
        );
        onProgress(
          TransactionFlowState(
            step: TransactionLifecycleStep.reverted,
            txHash: confirmation.txHash,
            approvalTxHash: approvalTxHash,
            explorerUrl: explorerUrl,
            feeWei: confirmation.actualFeeWei,
            message:
                'The transaction was reverted on-chain. No funds were moved.',
          ),
        );
      case ConfirmationOutcome.uncertainTimeout:
        await activityRepository.upsertRecord(
          walletAddress,
          ActivityRecord(
            id: recordId,
            kind: kind,
            status: ActivityStatus.uncertain,
            assetSymbol: token.symbol,
            decimals: token.decimals,
            amount: amount,
            timestamp: timestamp,
            networkName: config.networkName,
            txHash: confirmation.txHash,
            fromAddress: fromAddress,
            toAddress: toAddress,
          ),
        );
        onProgress(
          TransactionFlowState(
            step: TransactionLifecycleStep.temporarilyUnableToVerify,
            txHash: confirmation.txHash,
            approvalTxHash: approvalTxHash,
            explorerUrl: explorerUrl,
            message: 'Your transaction was submitted, but confirmation is still pending. Check Activity before sending again.',
          ),
        );
    }
  }

  void _emitError(Object error, TransactionProgressCallback onProgress) {
    final failure = BlockchainFailure.fromError(error);
    final step = failure.kind == BlockchainFailureKind.userRejected
        ? TransactionLifecycleStep.rejectedByUser
        : TransactionLifecycleStep.failedBeforeSubmission;
    onProgress(TransactionFlowState(step: step, message: failure.userMessage));
  }
}
