import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:privy_flutter/privy_flutter.dart';

final privyProvider = Provider<Privy>((ref) {
  final config = PrivyConfig(
    appId: dotenv.env['PRIVY_APP_ID']!,
    appClientId: dotenv.env['PRIVY_APP_CLIENT_ID']!,
    logLevel: PrivyLogLevel.verbose,
  );

  return Privy.init(config: config);
});

final privyAuthStateProvider = StreamProvider<AuthState>((ref) {
  final privy = ref.watch(privyProvider);

  return privy.authStateStream;
});
