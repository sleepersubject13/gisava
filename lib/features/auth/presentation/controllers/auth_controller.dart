import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/auth/data/privy_auth_repository_provider.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<void> loginWithGoogle() async {
    // Prevent multiple simultaneous login attempts
    if (state.isLoading) return;

    state = const AsyncLoading();

    try {
      final repository = ref.read(authRepositoryProvider);
      final result = await repository.loginWithGoogle();

      result.fold(
        onSuccess: (_) {
          state = const AsyncData(null);
        },
        onFailure: (error) {
          state = AsyncError(error, StackTrace.current);
        },
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
