import 'package:apumart/views/seller/seller_add_product_page.dart';
import 'package:apumart/views/seller/seller_home_page.dart';
import 'package:apumart/views/seller/seller_me_page.dart';
import 'package:apumart/views/seller/seller_message_page.dart';
import 'package:apumart/views/seller/seller_order_page.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:curved_labeled_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/cupertino.dart' show CupertinoButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apumart/firebase_options.dart';
import 'package:apumart/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Seller UI Flow — Integration Test', () {
    setUpAll(() async {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    });

    testWidgets('Seller can log in, reach Home, and navigate destinations', (
      tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('onboarding_seen');

      app.main();

      await _pumpUntilAny(tester, [
        find.text('Skip'),
        find.text('Next'),
        find.byType(TextField),
      ], timeout: const Duration(seconds: 20));

      await tester.pumpAndSettle(const Duration(seconds: 1));
      final skipBtn = find.text('Skip');
      final nextBtn = find.text('Next');

      if (skipBtn.evaluate().isNotEmpty) {
        await tester.tap(skipBtn.first, warnIfMissed: false);
        await tester.pumpAndSettle(const Duration(seconds: 1));
      } else if (nextBtn.evaluate().isNotEmpty) {
        for (var i = 0; i < 6; i++) {
          if (find.byType(TextField).evaluate().isNotEmpty) break;
          if (nextBtn.evaluate().isEmpty) break;
          await tester.tap(nextBtn.first, warnIfMissed: false);
          await tester.pumpAndSettle(const Duration(seconds: 1));
        }
      }

      await _pumpUntilFound(
        tester,
        find.byType(TextField),
        timeout: const Duration(seconds: 20),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'shyean123456789@gmail.com');
      await tester.pumpAndSettle();
      await tester.enterText(textFields.at(1), '123456');
      await tester.pumpAndSettle();

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      final loginButton = _findLoginButton();
      await tester.ensureVisible(loginButton);
      await tester.pumpAndSettle();
      await tester.tap(loginButton);

      await tester.pump(const Duration(milliseconds: 300));

      final deadline = DateTime.now().add(const Duration(seconds: 20));
      var reachedSellerHome = false;

      while (DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        if (find.byType(SellerPage).evaluate().isNotEmpty) {
          reachedSellerHome = true;
          break;
        }
        final errorTexts = <String>[
          'Invalid email',
          'Wrong password',
          'User not found',
        ];
        for (final err in errorTexts) {
          if (find.textContaining(err).evaluate().isNotEmpty) {
            throw TestFailure('Login rejected by server: "$err" visible.');
          }
        }
      }

      if (!reachedSellerHome) {
        throw TestFailure('Seller home did not load within 20s.');
      }

      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(ShomePage), findsOneWidget);
      expect(find.byType(CurvedNavigationBar), findsOneWidget);

      await _tapSellerDestination(tester, 'Home', find.byType(ShomePage));
      await _tapSellerDestination(tester, 'Message', find.byType(SMessagePage));
      await _tapSellerDestination(
        tester,
        'Product',
        find.byType(SAddproductPage),
      );
      await _tapSellerDestination(tester, 'Order', find.byType(SOrderPage));
      await _tapSellerDestination(tester, 'Me', find.byType(SMePage));
    });
  });
}

// ────────────────────────────────────────────────────────────────────────
// Helpers
// ────────────────────────────────────────────────────────────────────────

/// Pumps the widget tree until [finder] is found.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out after $timeout waiting for: $finder');
}

/// Pumps the widget tree until ANY of the [finders] match.
Future<void> _pumpUntilAny(
  WidgetTester tester,
  List<Finder> finders, {
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    for (final f in finders) {
      if (f.evaluate().isNotEmpty) return;
    }
  }
  throw TestFailure('Timed out after $timeout waiting for any of: $finders');
}

/// Finds the login CupertinoButton regardless of label or nested layout.
Finder _findLoginButton() {
  const labels = ['Login', 'Log In', 'Log in', 'Sign In', 'Sign in'];
  for (final label in labels) {
    final cupertino = find.widgetWithText(CupertinoButton, label);
    if (cupertino.evaluate().isNotEmpty) return cupertino;
  }
  final anyCupertino = find.byType(CupertinoButton);
  if (anyCupertino.evaluate().length == 1) return anyCupertino;
  for (final label in labels) {
    final filled = find.widgetWithText(FilledButton, label);
    if (filled.evaluate().isNotEmpty) return filled;
    final elevated = find.widgetWithText(ElevatedButton, label);
    if (elevated.evaluate().isNotEmpty) return elevated;
  }
  throw TestFailure('Could not find the login button.');
}

/// Taps a seller navigation item and verifies the page it opens.
Future<void> _tapSellerDestination(
  WidgetTester tester,
  String label,
  Finder page,
) async {
  final nav = find.byType(CurvedNavigationBar);
  expect(nav, findsOneWidget);

  final destination = find.descendant(of: nav, matching: find.text(label));
  expect(destination, findsOneWidget, reason: 'Missing "$label" destination');

  await tester.tap(destination);
  await tester.pumpAndSettle();
  expect(page, findsOneWidget, reason: '"$label" did not open its page');
}
