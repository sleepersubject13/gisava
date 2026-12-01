import 'package:flutter_test/flutter_test.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/features/auth/data/privy_auth_repository.dart';

class FakePrivyUser implements PrivyUser {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PrivyAuthRepository', () {
    late PrivyAuthRepository repository;
    late FakePrivyUser fakeUser;

    OAuthProvider? receivedProvider;
    String? receivedScheme;
    bool logoutCalled = false;

    setUp(() {
      fakeUser = FakePrivyUser();
      receivedProvider = null;
      receivedScheme = null;
      logoutCalled = false;

      repository = PrivyAuthRepository(
        googleLogin: ({required provider, required appUrlScheme}) async {
          receivedProvider = provider;
          receivedScheme = appUrlScheme;

          return Success<PrivyUser>(fakeUser);
        },
        logout: () async {
          logoutCalled = true;
        },
      );
    });

    test('uses Google OAuth with the GISAVA redirect scheme', () async {
      final result = await repository.loginWithGoogle();

      expect(receivedProvider, OAuthProvider.google);
      expect(receivedScheme, 'gisava');
      expect(result, isA<Success<PrivyUser>>());
    });

    test('returns the authenticated user on successful login', () async {
      final result = await repository.loginWithGoogle();

      expect(result, isA<Success<PrivyUser>>());

      result.fold(
        onSuccess: (user) => expect(user, same(fakeUser)),
        onFailure: (_) => fail('Expected successful authentication'),
      );
    });

    test('delegates logout to the supplied function', () async {
      await repository.logout();

      expect(logoutCalled, isTrue);
    });
  });
}
