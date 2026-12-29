import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/web3_client_provider.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/data/activity_repository_provider.dart';
import 'package:gisava/features/transactions/domain/activity_record.dart';

class ActivityController extends AsyncNotifier<List<ActivityRecord>> {
  @override
  Future<List<ActivityRecord>> build() async {
    final preview = ref.watch(devPreviewScenarioProvider);
    if (preview != PreviewScenario.off) {
      final repo = ref.watch(savingsRepositoryProvider);
      if (repo is PreviewSavingsRepository) {
        return repo.simulatedActivity;
      }
    }

    final address = await ref.watch(activeWalletAddressProvider.future);
    final activityRepo = ref.watch(activityRepositoryProvider);
    final records = await activityRepo.loadRecords(address);
    return _reconcilePending(address, records);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<List<ActivityRecord>> _reconcilePending(
    String walletAddress,
    List<ActivityRecord> records,
  ) async {
    final client = ref.read(web3ClientProvider);
    final activityRepo = ref.read(activityRepositoryProvider);
    final updated = List<ActivityRecord>.from(records);

    for (var i = 0; i < updated.length; i++) {
      final record = updated[i];
      final needsCheck =
          !record.isSimulated &&
          record.txHash != null &&
          (record.status == ActivityStatus.pending ||
              record.status == ActivityStatus.uncertain);

      if (!needsCheck) continue;

      try {
        final receipt = await client.getTransactionReceipt(record.txHash!);
        if (receipt == null) continue;

        final succeeded = receipt.status ?? true;
        final fee = receipt.gasUsed != null && receipt.effectiveGasPrice != null
            ? receipt.gasUsed! * receipt.effectiveGasPrice!.getInWei
            : null;

        final reconciled = record.copyWith(
          status: succeeded
              ? ActivityStatus.confirmed
              : ActivityStatus.reverted,
          feeWei: fee,
        );
        updated[i] = reconciled;
        await activityRepo.upsertRecord(walletAddress, reconciled);
      } catch (_) {
        // Keep current status when RPC verification is temporarily unavailable.
      }
    }

    return List.unmodifiable(updated);
  }
}

final activityControllerProvider =
    AsyncNotifierProvider<ActivityController, List<ActivityRecord>>(
      ActivityController.new,
      retry: (_, _) => null,
    );
