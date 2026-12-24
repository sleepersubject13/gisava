import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:privy_flutter/privy_flutter.dart';

class AuthAccountSummary {
  const AuthAccountSummary({
    required this.userId,
    required this.authMethodLabel,
    this.displayName,
    this.email,
  });

  final String userId;
  final String authMethodLabel;
  final String? displayName;
  final String? email;
}

/// Safely derives a user-facing account summary from the active Privy
/// session without exposing tokens or internal credentials.
final authAccountSummaryProvider = Provider<AuthAccountSummary?>((ref) {
  final authState = ref.watch(privyAuthStateProvider).asData?.value;
  if (authState is! Authenticated) {
    return null;
  }

  final user = authState.user;
  String? userId;
  List<LinkedAccounts> linked = const [];

  try {
    userId = user.id;
  } catch (_) {}

  try {
    linked = user.linkedAccounts;
  } catch (_) {}

  String? displayName;
  String? email;
  var method = 'Privy account';

  for (final account in linked) {
    if (account is GoogleOAuthAccount) {
      method = 'Google';
      email = account.email;
      displayName = account.name;
      break;
    }
    if (account is EmailAccount) {
      method = 'Email';
      email ??= account.emailAddress;
    }
  }

  return AuthAccountSummary(
    userId: userId ?? 'signed-in-user',
    authMethodLabel: method,
    displayName: displayName,
    email: email,
  );
});
