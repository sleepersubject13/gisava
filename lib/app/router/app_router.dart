import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/features/auth/presentation/screens/login_screen.dart';
import 'package:gisava/features/auth/presentation/screens/splash_screen.dart';
import 'package:gisava/features/home/presentation/screens/app_shell.dart';
import 'package:gisava/features/home/presentation/screens/home_screen.dart';
import 'package:gisava/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gisava/features/savings/presentation/screens/deposit_screen.dart';
import 'package:gisava/features/savings/presentation/screens/savings_screen.dart';
import 'package:gisava/features/savings/presentation/screens/withdraw_screen.dart';
import 'package:gisava/features/settings/presentation/screens/help_screen.dart';
import 'package:gisava/features/settings/presentation/screens/settings_screen.dart';
import 'package:gisava/features/transactions/presentation/screens/activity_screen.dart';
import 'package:gisava/features/wallet/presentation/screens/wallet_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'app_routes.dart';

GoRouter createAppRouter({
  required Listenable refreshListenable,
  required Ref ref,
}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(privyAuthStateProvider);
      final currentLocation = state.matchedLocation;
      final isOnSplash = currentLocation == AppRoutes.splash;
      final isPublicRoute =
          currentLocation == AppRoutes.login ||
          currentLocation == AppRoutes.onboarding;

      if (authState.isLoading || authState.hasError) {
        return isOnSplash ? null : AppRoutes.splash;
      }

      return authState.when(
        loading: () => AppRoutes.splash,
        error: (_, _) => AppRoutes.splash,
        data: (auth) {
          if (auth is NotReady || auth is AuthenticatedUnverified) {
            return isOnSplash ? null : AppRoutes.splash;
          }

          if (auth.isAuthenticated) {
            if (isOnSplash || currentLocation == AppRoutes.login) {
              return AppRoutes.home;
            }
            return null;
          }

          if (!isPublicRoute) {
            return AppRoutes.login;
          }

          return null;
        },
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.savings,
                builder: (context, state) => const SavingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activity,
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.wallet,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: AppRoutes.deposit,
        builder: (context, state) =>
            DepositScreen(initialTokenId: state.extra as String?),
      ),
      GoRoute(
        path: AppRoutes.withdraw,
        builder: (context, state) =>
            WithdrawScreen(initialTokenId: state.extra as String?),
      ),
      GoRoute(
        path: AppRoutes.help,
        builder: (context, state) => const HelpScreen(),
      ),
    ],
  );
}
