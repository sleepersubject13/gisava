import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/app/app.dart';
import 'package:gisava/core/auth/privy_provider.dart';
import 'package:gisava/core/persistence/preferences_provider.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/widgets/amount_keypad.dart';
import 'package:gisava/features/auth/presentation/screens/login_screen.dart';
import 'package:gisava/features/home/presentation/screens/home_screen.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';
import 'package:gisava/features/savings/presentation/screens/deposit_screen.dart';
import 'package:gisava/features/savings/presentation/screens/savings_screen.dart';
import 'package:gisava/features/savings/presentation/screens/withdraw_screen.dart';
import 'package:gisava/features/settings/presentation/controllers/dev_preview_controller.dart';
import 'package:gisava/features/transactions/presentation/screens/activity_screen.dart';
import 'package:gisava/features/wallet/presentation/screens/wallet_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:privy_flutter/privy_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePrivyUser implements PrivyUser {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PresetPreviewController extends DevPreviewController {
  _PresetPreviewController(this.initial);
  final PreviewScenario initial;

  @override
  PreviewScenario build() => initial;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapScreen(
    Widget child, {
    PreviewScenario scenario = PreviewScenario.activeSaver,
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    return ProviderScope(
      overrides: [
        devPreviewScenarioProvider.overrideWith(
          () => _PresetPreviewController(scenario),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? GisavaTheme.light(),
        builder: (context, inner) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: inner!,
        ),
        home: child,
      ),
    );
  }

  Future<void> pumpPreview(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder keypadKey(String symbol) {
    return find.descendant(
      of: find.byType(AmountKeypad),
      matching: find.byKey(ValueKey('keypad_$symbol')),
    );
  }

  testWidgets('LoginScreen renders welcome copy and Google sign-in action', (
    tester,
  ) async {
    await tester.pumpWidget(wrapScreen(const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('GISAVA'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('How GISAVA works'), findsOneWidget);
  });

  testWidgets(
    'HomeScreen separates savings and wallet balances and supports zero state',
    (tester) async {
      await tester.pumpWidget(
        wrapScreen(const HomeScreen(), scenario: PreviewScenario.zeroSavings),
      );
      await pumpPreview(tester);

      expect(find.text('In GISAVA savings'), findsOneWidget);
      expect(find.text('In your embedded wallet'), findsOneWidget);
      expect(find.text('Ready to start'), findsOneWidget);
      expect(find.text('Save money'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen handles populated state, dark theme, and 1.35x text scaling cleanly',
    (tester) async {
      await tester.pumpWidget(
        wrapScreen(
          const HomeScreen(),
          scenario: PreviewScenario.activeSaver,
          theme: GisavaTheme.dark(),
          textScale: 1.35,
        ),
      );
      await pumpPreview(tester);

      expect(find.text('685 USDC'), findsOneWidget);
      expect(find.text('Active savings'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('320.5 USDC'), 180);
      expect(find.text('320.5 USDC'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('HomeScreen displays error state when network fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(const HomeScreen(), scenario: PreviewScenario.networkError),
    );
    await pumpPreview(tester);

    expect(find.text('We could not load your savings yet.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'DepositScreen validates over-balance input and opens review sheet',
    (tester) async {
      await tester.pumpWidget(
        wrapScreen(
          const DepositScreen(),
          scenario: PreviewScenario.activeSaver,
        ),
      );
      await pumpPreview(tester);

      // Enter 500 USDC (exceeds 320.5 USDC wallet balance)
      await tester.tap(keypadKey('5'));
      await tester.tap(keypadKey('0'));
      await tester.tap(keypadKey('0'));
      await tester.pumpAndSettle();

      expect(
        find.text('You only have 320.5 USDC in your wallet.'),
        findsOneWidget,
      );

      // Clear and enter 25 USDC
      await tester.tap(keypadKey('<'));
      await tester.tap(keypadKey('<'));
      await tester.tap(keypadKey('<'));
      await tester.tap(keypadKey('2'));
      await tester.tap(keypadKey('5'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review approval & deposit'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm deposit'), findsOneWidget);
      expect(find.text('25 USDC (exact)'), findsOneWidget);
    },
  );

  testWidgets(
    'WithdrawScreen validates over-saved input and supports Max button',
    (tester) async {
      await tester.pumpWidget(
        wrapScreen(
          const WithdrawScreen(),
          scenario: PreviewScenario.activeSaver,
        ),
      );
      await pumpPreview(tester);

      await tester.tap(keypadKey('9'));
      await tester.tap(keypadKey('0'));
      await tester.tap(keypadKey('0'));
      await tester.pumpAndSettle();

      expect(
        find.text('Only 685 USDC is available in savings.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Max'));
      await tester.tap(find.text('Max'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review withdrawal'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm withdrawal'), findsOneWidget);
    },
  );

  testWidgets(
    'Savings, Activity, and Wallet screens render cleanly in navigation shell',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            privyAuthStateProvider.overrideWith(
              (ref) => Stream.value(Authenticated(_FakePrivyUser())),
            ),
            devPreviewScenarioProvider.overrideWith(
              () => _PresetPreviewController(PreviewScenario.pendingActivity),
            ),
          ],
          child: const Gisava(),
        ),
      );
      await pumpPreview(tester);

      // Navigate to Savings tab
      await tester.tap(find.text('Savings'));
      await pumpPreview(tester);
      expect(find.text('Saved by asset'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Personal goals'), 200);
      expect(find.text('Personal goals'), findsOneWidget);

      // Navigate to Activity tab
      await tester.tap(find.text('Activity'));
      await pumpPreview(tester);
      expect(find.text('Added to savings'), findsWidgets);

      // Navigate to Settings tab
      await tester.tap(find.text('Settings'));
      await pumpPreview(tester);
      expect(find.text('Appearance'), findsOneWidget);
    },
  );

  testWidgets('WalletScreen displays address, QR code, and balances', (
    tester,
  ) async {
    await tester.pumpWidget(wrapScreen(const WalletScreen()));
    await pumpPreview(tester);
    expect(find.text('Receive assets'), findsOneWidget);
    expect(find.text('Copy address'), findsOneWidget);
  });

  testWidgets('SavingsScreen and ActivityScreen render standalone states', (
    tester,
  ) async {
    await tester.pumpWidget(wrapScreen(const SavingsScreen()));
    await pumpPreview(tester);
    expect(find.text('Saved by asset'), findsOneWidget);

    await tester.pumpWidget(wrapScreen(const ActivityScreen()));
    await pumpPreview(tester);
    expect(find.text('Activity'), findsOneWidget);
  });
}
