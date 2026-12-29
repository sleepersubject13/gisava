import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main.dart` with the initialized [SharedPreferences] instance.
/// Defaults to `null` so widget tests that do not override persistence (such as
/// router tests) run cleanly with in-memory defaults.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
