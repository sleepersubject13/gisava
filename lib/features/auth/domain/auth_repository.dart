import 'package:privy_flutter/privy_flutter.dart';

abstract interface class AuthRepository {
  Future<Result<PrivyUser>> loginWithGoogle();

  Future<void> logout();
}
