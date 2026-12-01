import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/app/router/router_provider.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/app/app.dart';
import 'package:gisava/app/router/app_routes.dart';
import 'package:gisava/core/auth/privy_provider.dart';

void main() {
  testWidgets('redirects unauthenticated users to login', (tester) async {
    final container = ProviderContainer(
      overrides: [
        privyAuthStateProvider.overrideWith(
          (ref) => Stream.value(const Unauthenticated()),
        ),
      ],
    );

    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Gisava()),
    );

    await tester.pumpAndSettle();

    final router = container.read(routerProvider);

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
  });

  testWidgets('redirects authenticated users to home', (tester) async {
    final container = ProviderContainer(
      overrides: [
        privyAuthStateProvider.overrideWith(
          (ref) => Stream.value(Authenticated(FakePrivyUser())),
        ),
      ],
    );

    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Gisava()),
    );

    await tester.pumpAndSettle();

    final router = container.read(routerProvider);

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
  });
}

class FakePrivyUser implements PrivyUser {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
