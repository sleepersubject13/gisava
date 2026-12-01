import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_balance_controller.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:material_ui/material_ui.dart';

String formatWeiAsEth(BigInt wei) {
  final weiPerEth = BigInt.from(10).pow(18);

  final whole = wei ~/ weiPerEth;
  final fractional = (wei % weiPerEth)
      .toString()
      .padLeft(18, '0')
      .substring(0, 8);

  final trimmedFractional = fractional.replaceFirst(RegExp(r'0+$'), '');

  if (trimmedFractional.isEmpty) {
    return '$whole ETH';
  }

  return '$whole.$trimmedFractional ETH';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletState = ref.watch(walletControllerProvider);
    final balanceState = ref.watch(walletBalanceControllerProvider);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GISAVA'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(walletBalanceControllerProvider);
            },
            tooltip: 'Refresh balance',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: walletState.when(
              loading: () => const CircularProgressIndicator(),
              error: (error, stackTrace) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 16),
                  const Text('We could not load your wallet.'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      ref.invalidate(walletControllerProvider);
                    },
                    child: const Text('Try again'),
                  ),
                ],
              ),
              data: (wallet) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Your wallet', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  SelectableText(
                    wallet.address,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('Native balance', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  balanceState.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (error, stackTrace) => Column(
                      children: [
                        const Text('Could not load your balance.'),
                        TextButton(
                          onPressed: () {
                            ref.invalidate(walletBalanceControllerProvider);
                          },
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                    data: (balance) => Text(
                      formatWeiAsEth(balance),
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
