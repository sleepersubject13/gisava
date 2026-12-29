import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/blockchain/blockchain_error.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/data/savings_repository_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

const String kPreviewWalletAddress =
    '0x71C7656EC7ab88b098defB751B7401B5f6d8976F';

/// Resolves the active wallet address, using a deterministic preview address
/// when Development Preview mode is explicitly enabled.
final activeWalletAddressProvider = FutureProvider<String>((ref) async {
  final preview = ref.watch(devPreviewScenarioProvider);
  if (preview != PreviewScenario.off) {
    return kPreviewWalletAddress;
  }

  final wallet = await ref.watch(walletControllerProvider.future);
  return wallet.address;
}, retry: (_, _) => null);

class SavingsOverviewController extends AsyncNotifier<SavingsOverview> {
  @override
  Future<SavingsOverview> build() async {
    try {
      final repository = ref.watch(savingsRepositoryProvider);
      final address = await ref.watch(activeWalletAddressProvider.future);
      return await repository.fetchOverview(address);
    } catch (error) {
      throw BlockchainFailure.fromError(error);
    }
  }

  Future<void> refresh() async {
    final previous = state.asData?.value;
    if (previous == null) {
      state = const AsyncLoading();
    }
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final address = await ref.read(activeWalletAddressProvider.future);
      final fresh = await repository.fetchOverview(address);
      state = AsyncData(fresh);
    } catch (error, stackTrace) {
      state = AsyncError(BlockchainFailure.fromError(error), stackTrace);
    }
  }
}

final savingsOverviewProvider =
    AsyncNotifierProvider<SavingsOverviewController, SavingsOverview>(
      SavingsOverviewController.new,
      retry: (_, _) => null,
    );
