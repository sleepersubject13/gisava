import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/features/auth/presentation/screens/login_screen.dart';
import 'package:gisava/features/auth/presentation/screens/splash_screen.dart';
import 'package:gisava/features/home/presentation/screens/home_screen.dart';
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

          if (currentLocation == AppRoutes.home || isOnSplash) {
            return AppRoutes.login;
          }

          return null;
        },
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          return const SplashScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) {
          return const HomeScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) {
          return const LoginScreen();
        },
      ),
    ],
  );
}
