import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/blockchain_providers.dart';
import 'package:gisava/core/blockchain/network_config.dart';
import 'package:gisava/core/blockchain/web3_client_provider.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/web3_savings_repository.dart';
import 'package:gisava/features/savings/domain/savings_repository.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/data/activity_repository_provider.dart';

final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  final previewScenario = ref.watch(devPreviewScenarioProvider);
  if (previewScenario != PreviewScenario.off) {
    return PreviewSavingsRepository(scenario: previewScenario);
  }

  final client = ref.watch(web3ClientProvider);
  final config = ref.watch(blockchainConfigProvider);
  final executor = ref.watch(transactionExecutorProvider);
  final activityRepository = ref.watch(activityRepositoryProvider);

  return Web3SavingsRepository(
    client: client,
    config: config,
    loadAbi: () => ref.read(gisavaAbiProvider.future),
    executor: executor,
    activityRepository: activityRepository,
  );
});
