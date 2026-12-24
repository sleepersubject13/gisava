import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/widgets/gisava_mark.dart';
import 'package:material_ui/material_ui.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(privyAuthStateProvider);
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    final duration = GisavaMotion.duration(context, GisavaMotion.medium);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: duration,
              curve: GisavaMotion.standard,
              builder: (context, opacity, child) {
                return Opacity(opacity: opacity, child: child);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GisavaMark(size: 58),
                  const SizedBox(height: 20),
                  Text(
                    'GISAVA',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      letterSpacing: 3.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Wealth, gathered.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 36),
                  if (authState.hasError) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.errorSoft,
                        borderRadius: BorderRadius.circular(GisavaRadii.md),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'We could not start your wallet session.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.error,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Check your connection and configuration, then try again.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () {
                              ref.invalidate(privyProvider);
                              ref.invalidate(privyAuthStateProvider);
                            },
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: colors.forest,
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
