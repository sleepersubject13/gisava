import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/features/auth/domain/auth_repository.dart';

import 'privy_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final privy = ref.watch(privyProvider);

  return PrivyAuthRepository(
    googleLogin: privy.oAuth.login,
    logout: privy.logout,
  );
});
