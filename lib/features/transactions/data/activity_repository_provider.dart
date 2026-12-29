import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/persistence/preferences_provider.dart';
import 'package:gisava/features/transactions/domain/activity_repository.dart';

import 'local_activity_repository.dart';

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalActivityRepository(preferences: prefs);
});
