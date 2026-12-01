import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'package:gisava/features/auth/data/privy_auth_repository_provider.dart';
import 'package:gisava/features/auth/domain/auth_repository.dart';
import 'package:gisava/features/auth/presentation/controllers/auth_controller.dart';

class FakePrivyUser implements PrivyUser {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.loginResult, this.loginError});

  final Result<PrivyUser>? loginResult;
  final Exception? loginError;

  @override
  Future<Result<PrivyUser>> loginWithGoogle() async {
    if (loginError != null) {
      throw loginError!;
    }

    return loginResult!;
  }

  @override
  Future<void> logout() async {}
}

void main() {
  group('AuthController', () {
    test('sets a successful state when Google login succeeds', () async {
      final fakeUser = FakePrivyUser();

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWith(
            (ref) =>
                FakeAuthRepository(loginResult: Success<PrivyUser>(fakeUser)),
          ),
        ],
      );

      addTearDown(container.dispose);

      final controller = container.read(authControllerProvider.notifier);

      await controller.loginWithGoogle();

      final state = container.read(authControllerProvider);

      expect(state.hasValue, isTrue);
      expect(state, isA<AsyncData<void>>());
      expect(state.hasError, isFalse);
    });
    test('sets an error state when Google login fails', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWith(
            (ref) => FakeAuthRepository(
              loginResult: Failure<PrivyUser>(
                const PrivyException('Google login failed'),
              ),
            ),
          ),
        ],
      );

      addTearDown(container.dispose);

      final controller = container.read(authControllerProvider.notifier);

      await controller.loginWithGoogle();

      final state = container.read(authControllerProvider);

      expect(state, isA<AsyncError<void>>());
      expect(state.hasError, isTrue);
    });
    test(
      'sets an error state when the repository throws an exception',
      () async {
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWith(
              (ref) =>
                  FakeAuthRepository(loginError: Exception('Unexpected error')),
            ),
          ],
        );

        addTearDown(container.dispose);

        final controller = container.read(authControllerProvider.notifier);

        await controller.loginWithGoogle();

        final state = container.read(authControllerProvider);

        expect(state, isA<AsyncError<void>>());
        expect(state.hasError, isTrue);
      },
    );
  });
}
