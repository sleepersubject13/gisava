import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/blockchain/gisava_abi.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/transaction_executor.dart';
import 'package:gisava/features/savings/data/web3_savings_repository.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/transactions/data/local_activity_repository.dart';
import 'package:gisava/features/transactions/domain/activity_record.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web3dart/web3dart.dart';

class _FakeSigner implements EthereumTransactionSigner {
  final List<Map<String, dynamic>> signedPayloads = [];

  @override
  Future<Uint8List> signTransaction(
    Map<String, dynamic> transactionPayload,
  ) async {
    signedPayloads.add(transactionPayload);
    return Uint8List.fromList([0x02, 0xf8, 0x01, 0x80]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const walletAddress = '0x1234567890123456789012345678901234567890';
  const contractAddress = '0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const usdcAddress = '0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  String encodeUint256(BigInt value) =>
      '0x${value.toRadixString(16).padLeft(64, '0')}';

  String encodeBool(bool value) => '0x${(value ? '1' : '0').padLeft(64, '0')}';

  test(
    'fetchOverview returns wallet ETH honestly when contract is not set',
    () async {
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final method = body['method'] as String;
        final result = switch (method) {
          'eth_chainId' => '0x14a34', // 84532
          'eth_getBalance' => '0xde0b6b3a7640000', // 1 ETH
          _ => throw StateError('Unexpected RPC method: $method'),
        };
        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final web3 = Web3Client(NetworkConfig.baseSepoliaRpcUrl, mockClient);
      addTearDown(web3.dispose);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final config = BlockchainConfig.fromEnvironment(envOverride: const {});

      final repo = Web3SavingsRepository(
        client: web3,
        config: config,
        loadAbi: GisavaContractAbi.loadFromBundle,
        executor: BlockchainTransactionExecutor(client: web3, config: config),
        activityRepository: LocalActivityRepository(preferences: prefs),
      );

      final overview = await repo.fetchOverview(walletAddress);

      expect(overview.isContractConfigured, isFalse);
      expect(overview.assets.length, 1);
      expect(
        overview.assets.first.walletBalance,
        BigInt.parse('1000000000000000000'),
      );
      expect(overview.assets.first.savedBalance, BigInt.zero);
    },
  );

  test('ERC-20 deposit performs scoped approve before depositToken and records both', () async {
    var allowance = BigInt.zero;
    var sendCount = 0;
    final receiptRequests = <String, int>{};

    final mockClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final method = body['method'] as String;
      final params = body['params'] as List<dynamic>;

      Object? result;
      switch (method) {
        case 'eth_chainId':
          result = '0x14a34';
        case 'eth_call':
          final callObj = params.first as Map<String, dynamic>;
          final data = (callObj['data'] as String).toLowerCase();
          if (data.startsWith('0xdd62ed3e')) {
            // ERC-20 allowance(owner, spender)
            result = encodeUint256(allowance);
          } else {
            result = encodeBool(false);
          }
        case 'eth_getTransactionCount':
          result = '0x${sendCount.toRadixString(16)}';
        case 'eth_estimateGas':
          result = '0x15f90';
        case 'eth_gasPrice':
          result = '0x3b9aca00';
        case 'eth_getBalance':
          result = '0xde0b6b3a7640000';
        case 'eth_sendRawTransaction':
          sendCount++;
          result = sendCount == 1 ? '0x${'1' * 64}' : '0x${'2' * 64}';
          if (sendCount == 1) {
            allowance = BigInt.from(25000000);
          }
        case 'eth_getTransactionReceipt':
          final hash = params.first as String;
          receiptRequests[hash] = (receiptRequests[hash] ?? 0) + 1;
          result = {
            'transactionHash': hash,
            'transactionIndex': '0x0',
            'blockHash': '0x${'a' * 64}',
            'blockNumber': '0x10',
            'from': walletAddress,
            'to': contractAddress,
            'cumulativeGasUsed': '0xc350',
            'gasUsed': '0xc350',
            'effectiveGasPrice': '0x3b9aca00',
            'status': '0x1',
            'logs': <dynamic>[],
          };
        default:
          throw StateError('Unexpected RPC method: $method');
      }

      return http.Response(
        jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final web3 = Web3Client(NetworkConfig.baseSepoliaRpcUrl, mockClient);
    addTearDown(web3.dispose);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final activityRepo = LocalActivityRepository(preferences: prefs);
    final config = BlockchainConfig.fromEnvironment(
      envOverride: const {
        'GISAVA_CONTRACT_ADDRESS': contractAddress,
        'GISAVA_USDC_ADDRESS': usdcAddress,
        'GISAVA_USDC_DECIMALS': '6',
      },
    );

    final repo = Web3SavingsRepository(
      client: web3,
      config: config,
      loadAbi: GisavaContractAbi.loadFromBundle,
      executor: BlockchainTransactionExecutor(client: web3, config: config),
      activityRepository: activityRepo,
    );

    final signer = _FakeSigner();
    final steps = <TransactionLifecycleStep>[];

    await repo.deposit(
      request: DepositRequest(
        walletAddress: walletAddress,
        token: config.tokens[1],
        amount: BigInt.from(25000000),
      ),
      signer: signer,
      onProgress: (state) => steps.add(state.step),
    );

    expect(signer.signedPayloads.length, 2);
    expect(signer.signedPayloads[0]['to'], usdcAddress);
    expect(signer.signedPayloads[1]['to'], contractAddress);
    expect(steps, contains(TransactionLifecycleStep.approvalRequired));
    expect(steps, contains(TransactionLifecycleStep.approvalConfirmed));
    expect(steps.last, TransactionLifecycleStep.confirmed);

    final recorded = await activityRepo.loadRecords(walletAddress);
    expect(recorded.length, 2);
    expect(
      recorded.map((r) => r.kind),
      containsAll([ActivityKind.approval, ActivityKind.deposit]),
    );
    expect(recorded.every((r) => r.status == ActivityStatus.confirmed), isTrue);
  });

  test(
    'withdraw marks activity reverted when on-chain receipt status is 0x0',
    () async {
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final method = body['method'] as String;
        final params = body['params'] as List<dynamic>;

        final Object result = switch (method) {
          'eth_chainId' => '0x14a34',
          'eth_getTransactionCount' => '0x1',
          'eth_estimateGas' => '0x15f90',
          'eth_gasPrice' => '0x3b9aca00',
          'eth_getBalance' => '0xde0b6b3a7640000',
          'eth_sendRawTransaction' => '0x${'3' * 64}',
          'eth_getTransactionReceipt' => {
            'transactionHash': params.first,
            'transactionIndex': '0x0',
            'blockHash': '0x${'b' * 64}',
            'blockNumber': '0x11',
            'from': walletAddress,
            'to': contractAddress,
            'cumulativeGasUsed': '0xc350',
            'gasUsed': '0xc350',
            'effectiveGasPrice': '0x3b9aca00',
            'status': '0x0',
            'logs': <dynamic>[],
          },
          _ => throw StateError('Unexpected RPC method: $method'),
        };

        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final web3 = Web3Client(NetworkConfig.baseSepoliaRpcUrl, mockClient);
      addTearDown(web3.dispose);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final activityRepo = LocalActivityRepository(preferences: prefs);
      final config = BlockchainConfig.fromEnvironment(
        envOverride: const {'GISAVA_CONTRACT_ADDRESS': contractAddress},
      );

      final repo = Web3SavingsRepository(
        client: web3,
        config: config,
        loadAbi: GisavaContractAbi.loadFromBundle,
        executor: BlockchainTransactionExecutor(client: web3, config: config),
        activityRepository: activityRepo,
      );

      final steps = <TransactionLifecycleStep>[];
      await repo.withdraw(
        request: WithdrawalRequest(
          walletAddress: walletAddress,
          token: config.tokens.first,
          amount: BigInt.from(1000000000000000),
        ),
        signer: _FakeSigner(),
        onProgress: (state) => steps.add(state.step),
      );

      expect(steps.last, TransactionLifecycleStep.reverted);
      final recorded = await activityRepo.loadRecords(walletAddress);
      expect(recorded.single.kind, ActivityKind.withdrawal);
      expect(recorded.single.status, ActivityStatus.reverted);
    },
  );
}
