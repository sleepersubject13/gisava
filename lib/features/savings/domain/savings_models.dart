import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/formatting/token_amount.dart';

@immutable
class SavingsAssetBalance {
  SavingsAssetBalance({
    required this.token,
    required this.savedBalance,
    required this.walletBalance,
    BigInt? allowance,
    this.isSupportedForDeposit = true,
  }) : allowance = allowance ?? BigInt.zero;

  final ConfiguredToken token;
  final BigInt savedBalance;
  final BigInt walletBalance;
  final BigInt allowance;
  final bool isSupportedForDeposit;

  bool get hasSavings => savedBalance > BigInt.zero;

  bool get hasWalletBalance => walletBalance > BigInt.zero;

  String get formattedSaved =>
      TokenAmount.format(savedBalance, decimals: token.decimals);

  String get formattedWallet =>
      TokenAmount.format(walletBalance, decimals: token.decimals);
}

@immutable
class SavingsOverview {
  const SavingsOverview({
    required this.walletAddress,
    required this.assets,
    required this.isContractConfigured,
    required this.isContractPaused,
    required this.networkName,
    required this.chainId,
    required this.fetchedAt,
    this.contractAddress,
    this.isSimulated = false,
    this.configurationError,
  });

  final String walletAddress;
  final List<SavingsAssetBalance> assets;
  final bool isContractConfigured;
  final bool isContractPaused;
  final String networkName;
  final int chainId;
  final DateTime fetchedAt;
  final String? contractAddress;
  final bool isSimulated;
  final String? configurationError;

  bool get hasAnySavings => assets.any((a) => a.savedBalance > BigInt.zero);

  bool get hasAnyWalletFunds =>
      assets.any((a) => a.walletBalance > BigInt.zero);

  SavingsAssetBalance? assetById(String id) {
    for (final asset in assets) {
      if (asset.token.id == id) return asset;
    }
    return null;
  }

  /// Primary savings asset shown prominently: prefers USDC when present and
  /// funded (or configured with savings), otherwise falls back to ETH.
  SavingsAssetBalance? get primarySavingsAsset {
    if (assets.isEmpty) return null;
    for (final asset in assets) {
      if (!asset.token.isNative && asset.hasSavings) return asset;
    }
    for (final asset in assets) {
      if (asset.hasSavings) return asset;
    }
    for (final asset in assets) {
      if (!asset.token.isNative) return asset;
    }
    return assets.first;
  }

  SavingsAssetBalance? get nativeAsset {
    for (final asset in assets) {
      if (asset.token.isNative) return asset;
    }
    return null;
  }
}

/// Optional user-defined personal savings goal stored locally on the device.
/// Represents a motivational target only and does not create separate on-chain
/// locked vaults.
@immutable
class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.assetSymbol,
    required this.decimals,
    required this.createdAt,
  });

  final String id;
  final String name;
  final BigInt targetAmount;
  final String assetSymbol;
  final int decimals;
  final DateTime createdAt;

  String get formattedTarget =>
      TokenAmount.format(targetAmount, decimals: decimals);

  double progressForBalance(BigInt savedBalance) {
    if (targetAmount <= BigInt.zero || savedBalance <= BigInt.zero) {
      return 0;
    }
    if (savedBalance >= targetAmount) {
      return 1;
    }
    // Scale to 10,000 basis points in BigInt before converting to double so
    // large 18-decimal balances never overflow or lose precision.
    final scaled = (savedBalance * BigInt.from(10000)) ~/ targetAmount;
    return scaled.toInt() / 10000.0;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount.toString(),
      'assetSymbol': assetSymbol,
      'decimals': decimals,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id'] as String,
      name: json['name'] as String,
      targetAmount: BigInt.parse(json['targetAmount'] as String),
      assetSymbol: json['assetSymbol'] as String,
      decimals: json['decimals'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }

  static String encodeList(List<SavingsGoal> goals) {
    return jsonEncode(goals.map((g) => g.toJson()).toList());
  }

  static List<SavingsGoal> decodeList(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

@immutable
class DepositRequest {
  const DepositRequest({
    required this.walletAddress,
    required this.token,
    required this.amount,
  });

  final String walletAddress;
  final ConfiguredToken token;
  final BigInt amount;
}

@immutable
class WithdrawalRequest {
  const WithdrawalRequest({
    required this.walletAddress,
    required this.token,
    required this.amount,
  });

  final String walletAddress;
  final ConfiguredToken token;
  final BigInt amount;
}

enum TransactionLifecycleStep {
  idle,
  preparing,
  awaitingAuthorization,
  approvalRequired,
  approvalSubmitted,
  approvalConfirmed,
  transactionSubmitted,
  pendingConfirmation,
  confirmed,
  reverted,
  rejectedByUser,
  failedBeforeSubmission,
  temporarilyUnableToVerify,
}

@immutable
class TransactionFlowState {
  const TransactionFlowState({
    this.step = TransactionLifecycleStep.idle,
    this.message,
    this.txHash,
    this.approvalTxHash,
    this.explorerUrl,
    this.feeWei,
    this.isApprovalStep = false,
    this.isSimulated = false,
  });

  final TransactionLifecycleStep step;
  final String? message;
  final String? txHash;
  final String? approvalTxHash;
  final String? explorerUrl;
  final BigInt? feeWei;
  final bool isApprovalStep;
  final bool isSimulated;

  bool get isInFlight => switch (step) {
    TransactionLifecycleStep.preparing ||
    TransactionLifecycleStep.awaitingAuthorization ||
    TransactionLifecycleStep.approvalRequired ||
    TransactionLifecycleStep.approvalSubmitted ||
    TransactionLifecycleStep.approvalConfirmed ||
    TransactionLifecycleStep.transactionSubmitted ||
    TransactionLifecycleStep.pendingConfirmation => true,
    _ => false,
  };

  bool get isTerminal => switch (step) {
    TransactionLifecycleStep.confirmed ||
    TransactionLifecycleStep.reverted ||
    TransactionLifecycleStep.rejectedByUser ||
    TransactionLifecycleStep.failedBeforeSubmission ||
    TransactionLifecycleStep.temporarilyUnableToVerify => true,
    _ => false,
  };

  TransactionFlowState copyWith({
    TransactionLifecycleStep? step,
    String? message,
    String? txHash,
    String? approvalTxHash,
    String? explorerUrl,
    BigInt? feeWei,
    bool? isApprovalStep,
    bool? isSimulated,
  }) {
    return TransactionFlowState(
      step: step ?? this.step,
      message: message ?? this.message,
      txHash: txHash ?? this.txHash,
      approvalTxHash: approvalTxHash ?? this.approvalTxHash,
      explorerUrl: explorerUrl ?? this.explorerUrl,
      feeWei: feeWei ?? this.feeWei,
      isApprovalStep: isApprovalStep ?? this.isApprovalStep,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }
}
