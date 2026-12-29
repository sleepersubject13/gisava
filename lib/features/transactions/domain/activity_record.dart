import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/formatting/token_amount.dart';

enum ActivityKind { deposit, withdrawal, approval }

enum ActivityStatus { pending, confirmed, reverted, uncertain }

@immutable
class ActivityRecord {
  const ActivityRecord({
    required this.id,
    required this.kind,
    required this.status,
    required this.assetSymbol,
    required this.decimals,
    required this.amount,
    required this.timestamp,
    required this.networkName,
    this.txHash,
    this.fromAddress,
    this.toAddress,
    this.feeWei,
    this.isLocallyRecorded = true,
    this.isSimulated = false,
    this.note,
  });

  final String id;
  final ActivityKind kind;
  final ActivityStatus status;
  final String assetSymbol;
  final int decimals;
  final BigInt amount;
  final DateTime timestamp;
  final String networkName;
  final String? txHash;
  final String? fromAddress;
  final String? toAddress;
  final BigInt? feeWei;
  final bool isLocallyRecorded;
  final bool isSimulated;
  final String? note;

  String get formattedAmount => TokenAmount.format(amount, decimals: decimals);

  String? get formattedFeeEth => feeWei == null
      ? null
      : '${TokenAmount.format(feeWei!, decimals: 18, maxDisplayDecimals: 8)} ETH';

  String? get explorerUrl => txHash == null
      ? null
      : '${NetworkConfig.baseSepoliaExplorerUrl}/tx/$txHash';

  ActivityRecord copyWith({
    ActivityStatus? status,
    String? txHash,
    BigInt? feeWei,
    String? note,
  }) {
    return ActivityRecord(
      id: id,
      kind: kind,
      status: status ?? this.status,
      assetSymbol: assetSymbol,
      decimals: decimals,
      amount: amount,
      timestamp: timestamp,
      networkName: networkName,
      txHash: txHash ?? this.txHash,
      fromAddress: fromAddress,
      toAddress: toAddress,
      feeWei: feeWei ?? this.feeWei,
      isLocallyRecorded: isLocallyRecorded,
      isSimulated: isSimulated,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'kind': kind.name,
      'status': status.name,
      'assetSymbol': assetSymbol,
      'decimals': decimals,
      'amount': amount.toString(),
      'timestamp': timestamp.toUtc().toIso8601String(),
      'networkName': networkName,
      'txHash': txHash,
      'fromAddress': fromAddress,
      'toAddress': toAddress,
      'feeWei': feeWei?.toString(),
      'isLocallyRecorded': isLocallyRecorded,
      'isSimulated': isSimulated,
      'note': note,
    };
  }

  factory ActivityRecord.fromJson(Map<String, dynamic> json) {
    return ActivityRecord(
      id: json['id'] as String,
      kind: ActivityKind.values.byName(json['kind'] as String),
      status: ActivityStatus.values.byName(json['status'] as String),
      assetSymbol: json['assetSymbol'] as String,
      decimals: json['decimals'] as int,
      amount: BigInt.parse(json['amount'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
      networkName: json['networkName'] as String,
      txHash: json['txHash'] as String?,
      fromAddress: json['fromAddress'] as String?,
      toAddress: json['toAddress'] as String?,
      feeWei: json['feeWei'] == null
          ? null
          : BigInt.parse(json['feeWei'] as String),
      isLocallyRecorded: json['isLocallyRecorded'] as bool? ?? true,
      isSimulated: json['isSimulated'] as bool? ?? false,
      note: json['note'] as String?,
    );
  }

  static String encodeList(List<ActivityRecord> items) {
    return jsonEncode(items.map((item) => item.toJson()).toList());
  }

  static List<ActivityRecord> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ActivityRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
