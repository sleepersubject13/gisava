import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/persistence/preferences_provider.dart';

const _onboardingSeenKey = 'gisava.onboarding_seen';

class OnboardingController extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(_onboardingSeenKey) ?? false;
  }

  Future<void> markSeen() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setBool(_onboardingSeenKey, true);
  }

  Future<void> reset() async {
    state = false;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.remove(_onboardingSeenKey);
  }
}

final onboardingSeenProvider = NotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);
