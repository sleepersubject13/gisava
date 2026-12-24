import 'package:gisava/core/blockchain/blockchain_error.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/domain/savings_repository.dart';
import 'package:gisava/features/transactions/domain/activity_record.dart';

enum PreviewScenario {
  off,
  zeroSavings,
  activeSaver,
  pendingActivity,
  networkError,
}

extension PreviewScenarioLabel on PreviewScenario {
  String get label => switch (this) {
    PreviewScenario.off => 'Live Base Sepolia',
    PreviewScenario.zeroSavings => 'New saver (0 balance)',
    PreviewScenario.activeSaver => 'Active saver (ETH + USDC)',
    PreviewScenario.pendingActivity => 'Pending & failed activity',
    PreviewScenario.networkError => 'Network error state',
  };
}

/// Explicit development preview repository used ONLY when the developer opts
/// into a preview scenario. Simulated balances and transactions are marked
/// `isSimulated: true` and are never substituted silently for live RPC errors.
class PreviewSavingsRepository implements SavingsRepository {
  PreviewSavingsRepository({required this.scenario}) {
    _seedInitialBalances();
  }

  final PreviewScenario scenario;

  static const _usdcToken = ConfiguredToken(
    symbol: 'USDC',
    name: 'USD Coin',
    decimals: 6,
    isNative: false,
    contractAddressHex: '0x0000000000000000000000000000000000000001',
  );

  static const _ethToken = ConfiguredToken(
    symbol: 'ETH',
    name: 'Ether',
    decimals: 18,
    isNative: true,
  );

  static const String _previewContract =
      '0x000000000000000000000000000000000000615a';

  late BigInt _usdcWallet;
  late BigInt _usdcSaved;
  late BigInt _ethWallet;
  late BigInt _ethSaved;
  late BigInt _usdcAllowance;
  final List<ActivityRecord> _simulatedActivity = [];

  void _seedInitialBalances() {
    switch (scenario) {
      case PreviewScenario.off:
      case PreviewScenario.zeroSavings:
        _usdcWallet = BigInt.from(250000000); // 250 USDC in wallet
        _usdcSaved = BigInt.zero;
        _ethWallet = BigInt.parse('150000000000000000'); // 0.15 ETH
        _ethSaved = BigInt.zero;
        _usdcAllowance = BigInt.zero;
      case PreviewScenario.activeSaver:
      case PreviewScenario.pendingActivity:
        _usdcWallet = BigInt.from(320500000); // 320.50 USDC
        _usdcSaved = BigInt.from(685000000); // 685.00 USDC
        _ethWallet = BigInt.parse('240000000000000000'); // 0.24 ETH
        _ethSaved = BigInt.parse('450000000000000000'); // 0.45 ETH
        _usdcAllowance = BigInt.zero;
        _simulatedActivity.addAll(_buildSeededActivity());
      case PreviewScenario.networkError:
        _usdcWallet = BigInt.zero;
        _usdcSaved = BigInt.zero;
        _ethWallet = BigInt.zero;
        _ethSaved = BigInt.zero;
        _usdcAllowance = BigInt.zero;
    }
  }

  List<ActivityRecord> get simulatedActivity =>
      List.unmodifiable(_simulatedActivity);

  List<ActivityRecord> _buildSeededActivity() {
    final now = DateTime.now();
    return [
      if (scenario == PreviewScenario.pendingActivity)
        ActivityRecord(
          id: 'sim-pending-1',
          kind: ActivityKind.deposit,
          status: ActivityStatus.pending,
          assetSymbol: 'USDC',
          decimals: 6,
          amount: BigInt.from(45000000),
          timestamp: now.subtract(const Duration(minutes: 2)),
          networkName: 'Base Sepolia (Preview)',
          txHash: '0x7f1e9c3a2b0d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e90',
          fromAddress: '0xPreviewWallet',
          toAddress: _previewContract,
          isSimulated: true,
        ),
      ActivityRecord(
        id: 'sim-dep-1',
        kind: ActivityKind.deposit,
        status: ActivityStatus.confirmed,
        assetSymbol: 'USDC',
        decimals: 6,
        amount: BigInt.from(250000000),
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        networkName: 'Base Sepolia (Preview)',
        txHash: '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef',
        fromAddress: '0xPreviewWallet',
        toAddress: _previewContract,
        feeWei: BigInt.parse('18000000000000'),
        isSimulated: true,
      ),
      ActivityRecord(
        id: 'sim-app-1',
        kind: ActivityKind.approval,
        status: ActivityStatus.confirmed,
        assetSymbol: 'USDC',
        decimals: 6,
        amount: BigInt.from(250000000),
        timestamp: now.subtract(const Duration(days: 1, hours: 3, minutes: 2)),
        networkName: 'Base Sepolia (Preview)',
        txHash:
            '0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef12345678',
        fromAddress: '0xPreviewWallet',
        toAddress: _usdcToken.contractAddressHex,
        feeWei: BigInt.parse('11000000000000'),
        isSimulated: true,
      ),
      ActivityRecord(
        id: 'sim-wd-1',
        kind: ActivityKind.withdrawal,
        status: ActivityStatus.confirmed,
        assetSymbol: 'ETH',
        decimals: 18,
        amount: BigInt.parse('50000000000000000'),
        timestamp: now.subtract(const Duration(days: 4)),
        networkName: 'Base Sepolia (Preview)',
        txHash: '0x9876543210fedcba9876543210fedcba9876543210fedcba9876543210fedcba',
        fromAddress: _previewContract,
        toAddress: '0xPreviewWallet',
        feeWei: BigInt.parse('21000000000000'),
        isSimulated: true,
      ),
      if (scenario == PreviewScenario.pendingActivity)
        ActivityRecord(
          id: 'sim-fail-1',
          kind: ActivityKind.deposit,
          status: ActivityStatus.reverted,
          assetSymbol: 'USDC',
          decimals: 6,
          amount: BigInt.from(500000000),
          timestamp: now.subtract(const Duration(days: 5)),
          networkName: 'Base Sepolia (Preview)',
          txHash: '0x4444555566667777888899990000aaaabbbbccccddddeeeeffff111122223333',
          fromAddress: '0xPreviewWallet',
          toAddress: _previewContract,
          feeWei: BigInt.parse('15000000000000'),
          isSimulated: true,
          note: 'Simulated revert: balance changed before confirmation.',
        ),
    ];
  }

  @override
  Future<SavingsOverview> fetchOverview(String walletAddress) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (scenario == PreviewScenario.networkError) {
      throw const BlockchainFailure(
        kind: BlockchainFailureKind.networkUnavailable,
        userMessage:
            'Simulated network error. Check your connection and try again.',
      );
    }

    return SavingsOverview(
      walletAddress: walletAddress,
      assets: [
        SavingsAssetBalance(
          token: _usdcToken,
          savedBalance: _usdcSaved,
          walletBalance: _usdcWallet,
          allowance: _usdcAllowance,
          isSupportedForDeposit: true,
        ),
        SavingsAssetBalance(
          token: _ethToken,
          savedBalance: _ethSaved,
          walletBalance: _ethWallet,
          isSupportedForDeposit: true,
        ),
      ],
      isContractConfigured: true,
      isContractPaused: false,
      contractAddress: _previewContract,
      networkName: 'Base Sepolia (Preview)',
      chainId: NetworkConfig.baseSepoliaChainId,
      fetchedAt: DateTime.now(),
      isSimulated: true,
    );
  }

  @override
  Future<BigInt?> estimateDepositFee(DepositRequest request) async {
    return BigInt.parse('24000000000000'); // ~0.000024 ETH
  }

  @override
  Future<BigInt?> estimateWithdrawFee(WithdrawalRequest request) async {
    return BigInt.parse('21000000000000'); // ~0.000021 ETH
  }

  @override
  Future<void> deposit({
    required DepositRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {
    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.preparing,
        isSimulated: true,
        message: 'Preparing simulated deposit.',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));

    if (!request.token.isNative && _usdcAllowance < request.amount) {
      onProgress(
        TransactionFlowState(
          step: TransactionLifecycleStep.approvalRequired,
          isApprovalStep: true,
          isSimulated: true,
          message: 'Simulated approval for ${request.token.symbol} spending.',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));

      const approvalHash =
          '0xpreviewapproval000000000000000000000000000000000000000000000001';
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.approvalSubmitted,
          isApprovalStep: true,
          isSimulated: true,
          approvalTxHash: approvalHash,
          txHash: approvalHash,
          message: 'Simulated approval submitted.',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 550));
      _usdcAllowance = request.amount;
      onProgress(
        const TransactionFlowState(
          step: TransactionLifecycleStep.approvalConfirmed,
          isApprovalStep: true,
          isSimulated: true,
          approvalTxHash: approvalHash,
          message: 'Simulated approval confirmed.',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.awaitingAuthorization,
        isSimulated: true,
        message: 'Simulated authorization.',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));

    const txHash =
        '0xpreviewdeposit0000000000000000000000000000000000000000000000002';
    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.pendingConfirmation,
        isSimulated: true,
        txHash: txHash,
        message: 'Waiting for simulated confirmation.',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 700));

    if (request.token.isNative) {
      if (_ethWallet >= request.amount) {
        _ethWallet -= request.amount;
        _ethSaved += request.amount;
      }
    } else {
      if (_usdcWallet >= request.amount) {
        _usdcWallet -= request.amount;
        _usdcSaved += request.amount;
        _usdcAllowance = BigInt.zero;
      }
    }

    _simulatedActivity.insert(
      0,
      ActivityRecord(
        id: 'sim-${DateTime.now().microsecondsSinceEpoch}',
        kind: ActivityKind.deposit,
        status: ActivityStatus.confirmed,
        assetSymbol: request.token.symbol,
        decimals: request.token.decimals,
        amount: request.amount,
        timestamp: DateTime.now(),
        networkName: 'Base Sepolia (Preview)',
        txHash: txHash,
        fromAddress: request.walletAddress,
        toAddress: _previewContract,
        feeWei: BigInt.parse('19000000000000'),
        isSimulated: true,
      ),
    );

    onProgress(
      TransactionFlowState(
        step: TransactionLifecycleStep.confirmed,
        isSimulated: true,
        txHash: txHash,
        feeWei: BigInt.parse('19000000000000'),
        message: 'Simulated deposit confirmed (no real on-chain transaction).',
      ),
    );
  }

  @override
  Future<void> withdraw({
    required WithdrawalRequest request,
    required EthereumTransactionSigner signer,
    required TransactionProgressCallback onProgress,
  }) async {
    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.preparing,
        isSimulated: true,
        message: 'Preparing simulated withdrawal.',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));

    const txHash =
        '0xpreviewwithdraw000000000000000000000000000000000000000000000003';
    onProgress(
      const TransactionFlowState(
        step: TransactionLifecycleStep.pendingConfirmation,
        isSimulated: true,
        txHash: txHash,
        message: 'Waiting for simulated confirmation.',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (request.token.isNative) {
      if (_ethSaved >= request.amount) {
        _ethSaved -= request.amount;
        _ethWallet += request.amount;
      }
    } else {
      if (_usdcSaved >= request.amount) {
        _usdcSaved -= request.amount;
        _usdcWallet += request.amount;
      }
    }

    _simulatedActivity.insert(
      0,
      ActivityRecord(
        id: 'sim-${DateTime.now().microsecondsSinceEpoch}',
        kind: ActivityKind.withdrawal,
        status: ActivityStatus.confirmed,
        assetSymbol: request.token.symbol,
        decimals: request.token.decimals,
        amount: request.amount,
        timestamp: DateTime.now(),
        networkName: 'Base Sepolia (Preview)',
        txHash: txHash,
        fromAddress: _previewContract,
        toAddress: request.walletAddress,
        feeWei: BigInt.parse('17000000000000'),
        isSimulated: true,
      ),
    );

    onProgress(
      TransactionFlowState(
        step: TransactionLifecycleStep.confirmed,
        isSimulated: true,
        txHash: txHash,
        feeWei: BigInt.parse('17000000000000'),
        message:
            'Simulated withdrawal confirmed (no real on-chain transaction).',
      ),
    );
  }
}
