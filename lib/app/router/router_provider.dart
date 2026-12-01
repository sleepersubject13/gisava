import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app_router.dart';
import 'router_refresh_notifier.dart';

final routerRefreshNotifierProvider = Provider<RouterRefreshNotifier>((ref) {
  final notifier = RouterRefreshNotifier(ref);

  ref.onDispose(notifier.dispose);

  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(routerRefreshNotifierProvider);

  final router = createAppRouter(refreshListenable: refreshNotifier, ref: ref);

  ref.onDispose(router.dispose);

  return router;
});
