import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/persistence/preferences_provider.dart';
import 'package:material_ui/material_ui.dart';

const _themeModeKey = 'gisava.theme_mode';
const _hideBalancesKey = 'gisava.hide_balances';
const _reducedMotionKey = 'gisava.reduced_motion';

@immutable
class AppAppearanceState {
  const AppAppearanceState({
    this.themeMode = ThemeMode.system,
    this.hideBalances = false,
    this.reduceMotion = false,
  });

  final ThemeMode themeMode;
  final bool hideBalances;
  final bool reduceMotion;

  AppAppearanceState copyWith({
    ThemeMode? themeMode,
    bool? hideBalances,
    bool? reduceMotion,
  }) {
    return AppAppearanceState(
      themeMode: themeMode ?? this.themeMode,
      hideBalances: hideBalances ?? this.hideBalances,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }
}

class AppAppearanceController extends Notifier<AppAppearanceState> {
  @override
  AppAppearanceState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final rawMode = prefs?.getString(_themeModeKey);
    final themeMode = switch (rawMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return AppAppearanceState(
      themeMode: themeMode,
      hideBalances: prefs?.getBool(_hideBalancesKey) ?? false,
      reduceMotion: prefs?.getBool(_reducedMotionKey) ?? false,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(_themeModeKey, mode.name);
  }

  Future<void> toggleHideBalances() async {
    final next = !state.hideBalances;
    state = state.copyWith(hideBalances: next);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setBool(_hideBalancesKey, next);
  }

  Future<void> setReduceMotion(bool value) async {
    state = state.copyWith(reduceMotion: value);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setBool(_reducedMotionKey, value);
  }
}

final appAppearanceProvider =
    NotifierProvider<AppAppearanceController, AppAppearanceState>(
      AppAppearanceController.new,
    );
