import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/app/router/app_routes.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/widgets/gisava_mark.dart';
import 'package:gisava/features/auth/presentation/controllers/auth_controller.dart';
import 'package:gisava/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:privy_flutter/privy_flutter.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.gisavaColors;
    final authState = ref.watch(authControllerProvider);
    final onboardingSeen = ref.watch(onboardingSeenProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [GisavaMark(size: 48)],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'GISAVA',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      letterSpacing: 3.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Wealth, gathered.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(GisavaRadii.lg),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AccumulationMosaic(
                          fillFraction: 0.35,
                          height: 66,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Build your savings, your way.',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A simple, non-custodial space to set digital assets '
                          'aside at your own pace.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                        if (!onboardingSeen) ...[
                          const SizedBox(height: 14),
                          const _IntroBullet(
                            text: 'Save at your own pace, with no lockups',
                          ),
                          const SizedBox(height: 6),
                          const _IntroBullet(
                            text: 'Your embedded wallet stays in your control',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: authState.isLoading
                        ? null
                        : () {
                            ref
                                .read(onboardingSeenProvider.notifier)
                                .markSeen();
                            ref
                                .read(authControllerProvider.notifier)
                                .loginWithGoogle();
                          },
                    child: authState.isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text('Signing in with Google...'),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.login_rounded, size: 20),
                              SizedBox(width: 10),
                              Text('Continue with Google'),
                            ],
                          ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.onboarding),
                    child: const Text('How GISAVA works'),
                  ),
                  if (authState.hasError) ...[
                    const SizedBox(height: 12),
                    _AuthErrorBanner(
                      message: _formatAuthError(authState.error),
                      onRetry: () {
                        ref
                            .read(authControllerProvider.notifier)
                            .loginWithGoogle();
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Your embedded Ethereum wallet is created automatically via '
                    'Privy when you sign in. Currently running on Base Sepolia '
                    'test network.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatAuthError(Object? error) {
    final text = error?.toString().toLowerCase() ?? '';
    if (text.contains('cancel')) {
      return 'Google sign-in was cancelled. Tap above whenever you are ready to try again.';
    }
    if (error is PrivyException) {
      return 'Could not complete Google sign-in (${error.message}). Please try again.';
    }
    return 'Sign-in could not be completed. Check your connection and try again.';
  }
}

class _IntroBullet extends StatelessWidget {
  const _IntroBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    return Row(
      children: [
        Icon(Icons.check_rounded, size: 16, color: colors.success),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.ink, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.errorSoft,
        borderRadius: BorderRadius.circular(GisavaRadii.md),
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 18, color: colors.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sign-in did not finish',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.ink),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
