import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/persistence/preferences_provider.dart';
import 'package:gisava/features/savings/domain/savings_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoalsRepository {
  GoalsRepository({required this.preferences});

  final SharedPreferences? preferences;
  final Map<String, List<SavingsGoal>> _memoryFallback = {};

  static String _key(String walletAddress) =>
      'gisava.goals.${walletAddress.toLowerCase()}';

  Future<List<SavingsGoal>> loadGoals(String walletAddress) async {
    final key = _key(walletAddress);
    final prefs = preferences;
    if (prefs == null) {
      return List<SavingsGoal>.from(_memoryFallback[key] ?? const []);
    }

    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      return SavingsGoal.decodeList(raw);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveGoals(String walletAddress, List<SavingsGoal> goals) async {
    final key = _key(walletAddress);
    final prefs = preferences;
    if (prefs == null) {
      _memoryFallback[key] = List<SavingsGoal>.from(goals);
      return;
    }

    await prefs.setString(key, SavingsGoal.encodeList(goals));
  }
}

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return GoalsRepository(preferences: prefs);
});
