import 'package:gisava/features/auth/domain/auth_repository.dart';
import 'package:privy_flutter/privy_flutter.dart';

typedef GoogleLogin = Future<Result<PrivyUser>> Function({
  required OAuthProvider provider,
  required String appUrlScheme,
});

class PrivyAuthRepository implements AuthRepository {
  PrivyAuthRepository({required this._googleLogin, required this._logout});

  final GoogleLogin _googleLogin;
  final Future<void> Function() _logout;

  @override
  Future<Result<PrivyUser>> loginWithGoogle() {
    return _googleLogin(provider: OAuthProvider.google, appUrlScheme: 'gisava');
  }

  @override
  Future<void> logout() {
    return _logout();
  }
}
