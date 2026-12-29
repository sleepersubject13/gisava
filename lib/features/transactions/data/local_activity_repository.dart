import 'package:gisava/features/transactions/domain/activity_record.dart';
import 'package:gisava/features/transactions/domain/activity_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists locally initiated transactions per wallet address so switching
/// accounts or logging out never mixes transaction histories across users.
class LocalActivityRepository implements ActivityRepository {
  LocalActivityRepository({required this.preferences});

  final SharedPreferences? preferences;
  final Map<String, List<ActivityRecord>> _memoryFallback = {};

  static const int _maxStoredRecords = 100;

  static String _storageKey(String walletAddress) =>
      'gisava.activity.${walletAddress.toLowerCase()}';

  @override
  Future<List<ActivityRecord>> loadRecords(String walletAddress) async {
    final key = _storageKey(walletAddress);
    final prefs = preferences;
    if (prefs == null) {
      return List<ActivityRecord>.from(_memoryFallback[key] ?? const []);
    }

    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final list = ActivityRecord.decodeList(raw);
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> upsertRecord(String walletAddress, ActivityRecord record) async {
    final key = _storageKey(walletAddress);
    final existing = List<ActivityRecord>.from(
      await loadRecords(walletAddress),
    );
    final idx = existing.indexWhere((item) => item.id == record.id);
    if (idx >= 0) {
      existing[idx] = record;
    } else {
      existing.insert(0, record);
    }

    existing.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final trimmed = existing.take(_maxStoredRecords).toList();

    final prefs = preferences;
    if (prefs == null) {
      _memoryFallback[key] = trimmed;
      return;
    }

    await prefs.setString(key, ActivityRecord.encodeList(trimmed));
  }

  @override
  Future<void> clearForWallet(String walletAddress) async {
    final key = _storageKey(walletAddress);
    _memoryFallback.remove(key);
    await preferences?.remove(key);
  }
}
