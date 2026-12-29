import 'activity_record.dart';

abstract interface class ActivityRepository {
  Future<List<ActivityRecord>> loadRecords(String walletAddress);

  Future<void> upsertRecord(String walletAddress, ActivityRecord record);

  Future<void> clearForWallet(String walletAddress);
}
