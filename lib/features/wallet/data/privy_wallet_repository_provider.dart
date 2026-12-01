import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/features/wallet/domain/wallet_repository.dart';

import 'privy_wallet_repository.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  final privy = ref.watch(privyProvider);

  return PrivyWalletRepository(getUser: privy.getUser);
});
