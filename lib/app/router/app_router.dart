import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_routes.dart';

final appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) {
        return const Placeholder();
      },
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) {
        return const Placeholder();
      },
    ),
  ],
);