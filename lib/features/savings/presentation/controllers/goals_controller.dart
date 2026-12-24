import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/savings/data/goals_repository.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:gisava/features/savings/presentation/controllers/savings_controller.dart';

class GoalsController extends AsyncNotifier<List<SavingsGoal>> {
  @override
  Future<List<SavingsGoal>> build() async {
    final address = await ref.watch(activeWalletAddressProvider.future);
    final repository = ref.watch(goalsRepositoryProvider);
    return repository.loadGoals(address);
  }

  Future<void> addGoal({
    required String name,
    required BigInt targetAmount,
    required String assetSymbol,
    required int decimals,
  }) async {
    final address = await ref.read(activeWalletAddressProvider.future);
    final repository = ref.read(goalsRepositoryProvider);
    final current = List<SavingsGoal>.from(state.asData?.value ?? const []);
    final goal = SavingsGoal(
      id: 'goal-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      targetAmount: targetAmount,
      assetSymbol: assetSymbol,
      decimals: decimals,
      createdAt: DateTime.now(),
    );
    current.insert(0, goal);
    state = AsyncData(List.unmodifiable(current));
    await repository.saveGoals(address, current);
  }

  Future<void> removeGoal(String goalId) async {
    final address = await ref.read(activeWalletAddressProvider.future);
    final repository = ref.read(goalsRepositoryProvider);
    final current = List<SavingsGoal>.from(state.asData?.value ?? const [])
      ..removeWhere((g) => g.id == goalId);
    state = AsyncData(List.unmodifiable(current));
    await repository.saveGoals(address, current);
  }
}

final goalsControllerProvider =
    AsyncNotifierProvider<GoalsController, List<SavingsGoal>>(
      GoalsController.new,
    );
