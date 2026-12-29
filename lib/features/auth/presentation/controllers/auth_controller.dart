import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/auth/data/privy_auth_repository_provider.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/presentation/controllers/goals_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';
import 'package:gisava/features/savings/presentation/controllers/transaction_flow_controller.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/presentation/controllers/activity_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_balance_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<void> loginWithGoogle() async {
    // Prevent multiple simultaneous login attempts
    if (state.isLoading) return;

    state = const AsyncLoading();

    try {
      final repository = ref.read(authRepositoryProvider);
      final result = await repository.loginWithGoogle();

      result.fold(
        onSuccess: (_) {
          state = const AsyncData(null);
        },
        onFailure: (error) {
          state = AsyncError(error, StackTrace.current);
        },
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> logout() async {
    if (state.isLoading) return;

    state = const AsyncLoading();

    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.logout();

      // Clear session-scoped wallet, savings, and transaction state so a
      // subsequent account cannot observe stale balances or pending flows.
      ref
          .read(devPreviewScenarioProvider.notifier)
          .setScenario(PreviewScenario.off);
      ref.read(transactionFlowControllerProvider.notifier).reset();
      ref.invalidate(walletControllerProvider);
      ref.invalidate(walletBalanceControllerProvider);
      ref.invalidate(activeWalletAddressProvider);
      ref.invalidate(savingsOverviewProvider);
      ref.invalidate(goalsControllerProvider);
      ref.invalidate(activityControllerProvider);

      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
