import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletState = ref.watch(walletControllerProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('GISAVA')),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
