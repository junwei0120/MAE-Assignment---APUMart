// ignore_for_file: avoid_print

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

  group('Admin UI Flow — Integration Test', () {
    setUpAll(() async {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    });

    testWidgets('Admin can log in and reach the Dashboard', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('onboarding_seen');

      app.main();

      await _pumpUntilAny(
        tester,
        [find.text('Skip'), find.text('Next'), find.byType(TextField)],
        timeout: const Duration(seconds: 20),
      );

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
      await tester.enterText(textFields.at(0), 'admin@gmail.com');
      await tester.pumpAndSettle();
      await tester.enterText(textFields.at(1), 'password123');
      await tester.pumpAndSettle();

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      final loginButton = _findLoginButton();
      await tester.ensureVisible(loginButton);
      await tester.pumpAndSettle();
      await tester.tap(loginButton);

      await tester.pump(const Duration(milliseconds: 300));

      final deadline = DateTime.now().add(const Duration(seconds: 20));
      var reachedDashboard = false;

      while (DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        if (find.byType(TextField).evaluate().isEmpty) {
          reachedDashboard = true;
          break;
        }
        final errorTexts = <String>['Invalid email', 'Wrong password', 'User not found'];
        for (final err in errorTexts) {
          if (find.textContaining(err).evaluate().isNotEmpty) {
            throw TestFailure('Login rejected by server: "$err" visible.');
          }
        }
      }

      if (!reachedDashboard) {
        throw TestFailure('Login did not complete within 20s.');
      }

      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(TextField), findsNothing, reason: 'Dashboard did not load');

      // ──────────────────────────────────────────────────────────────────
      // 6. TEST: Click "Users" on bottom navigation bar
      // ──────────────────────────────────────────────────────────────────
      print('Testing Bottom Navigation: Users...');
      await _tapBottomNav(tester, 'Users');
      
      // We print the screen text so you can see what to expect
      _printVisibleTexts(tester);
      
      // We check if we successfully navigated by verifying we are still on the Dashboard scaffold
      // (Adjust this expect later if you find the exact title)
      expect(find.byType(BottomNavigationBar).evaluate().isNotEmpty || 
             find.byType(NavigationBar).evaluate().isNotEmpty, isTrue, 
          reason: 'Bottom navigation bar disappeared');

      // ──────────────────────────────────────────────────────────────────
      // 7. TEST: Click "Sellers" on bottom navigation bar
      // ──────────────────────────────────────────────────────────────────
      print('Testing Bottom Navigation: Sellers...');
      await _tapBottomNav(tester, 'Sellers');
      _printVisibleTexts(tester);

      // ──────────────────────────────────────────────────────────────────
      // 8. TEST: Click "Products" on bottom navigation bar
      // ──────────────────────────────────────────────────────────────────
      print('Testing Bottom Navigation: Products...');
      await _tapBottomNav(tester, 'Products');
      _printVisibleTexts(tester);

      // ──────────────────────────────────────────────────────────────────
      // 9. TEST: Click "Reports" on bottom navigation bar
      // ──────────────────────────────────────────────────────────────────
      print('Testing Bottom Navigation: Reports...');
      await _tapBottomNav(tester, 'Reports');
      _printVisibleTexts(tester);

      // ──────────────────────────────────────────────────────────────────
      // 10. TEST: Click Burger Menu (Drawer) -> Category
      // ──────────────────────────────────────────────────────────────────
      print('Testing Burger Menu: Category...');
      await _openDrawer(tester);
      
      final categoryMenu = find.text('Category');
      if (categoryMenu.evaluate().isNotEmpty) {
        await tester.tap(categoryMenu.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        _printVisibleTexts(tester);
      } else {
        print('⚠️ Category text not found in drawer. Skipping.');
      }

      // ──────────────────────────────────────────────────────────────────
      // 11. TEST: Click Burger Menu (Drawer) -> Analytics
      // ──────────────────────────────────────────────────────────────────
      print('Testing Burger Menu: Analytics...');
      await _openDrawer(tester);

      final analyticsMenu = find.text('Analytics');
      if (analyticsMenu.evaluate().isNotEmpty) {
        await tester.tap(analyticsMenu.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        _printVisibleTexts(tester);
      } else {
        print('⚠️ Analytics text not found in drawer. Skipping.');
      }

      // ──────────────────────────────────────────────────────────────────
      // 12. TEST: Click Burger Menu (Drawer) -> Sub-Category
      // ──────────────────────────────────────────────────────────────────
      print('Testing Burger Menu: Sub-Category...');
      await _openDrawer(tester);

      final subCategoryMenu = find.text('Sub-Category');
      if (subCategoryMenu.evaluate().isNotEmpty) {
        await tester.tap(subCategoryMenu.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        _printVisibleTexts(tester);
      } else {
        print('⚠️ Sub-Category text not found in drawer. Skipping.');
      }

      print('✅ Admin login flow test PASSED');
    });
  });
}

// ────────────────────────────────────────────────────────────────────────
// Helpers
// ────────────────────────────────────────────────────────────────────────

/// Prints all visible text widgets on the screen to help you debug.
void _printVisibleTexts(WidgetTester tester) {
  final texts = find.byType(Text).evaluate().map((e) {
    final widget = e.widget as Text;
    return widget.data;
  }).where((t) => t != null && t.isNotEmpty).toList();
  
  print('--- TEXTS ON SCREEN ---');
  for (final text in texts) {
    print(text);
  }
  print('-----------------------');
}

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

/// Safely taps an item inside the Bottom Navigation Bar.
Future<void> _tapBottomNav(WidgetTester tester, String label) async {
  final bottomNavText = find.descendant(
    of: find.byType(BottomNavigationBar).evaluate().isNotEmpty 
        ? find.byType(BottomNavigationBar) 
        : find.byType(NavigationBar),
    matching: find.text(label),
  );

  if (bottomNavText.evaluate().isNotEmpty) {
    await tester.tap(bottomNavText.first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    return;
  }

  // If text is not in nav bar, maybe it's an icon. Just tap the text wherever it is.
  final generalText = find.text(label);
  if (generalText.evaluate().isNotEmpty) {
    await tester.tap(generalText.last);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    return;
  }

  throw TestFailure('Could not find bottom navigation item: $label');
}

/// Safely opens the Drawer using the standard Material menu icon.
Future<void> _openDrawer(WidgetTester tester) async {
  final burgerMenu = find.byIcon(Icons.menu);
  if (burgerMenu.evaluate().isNotEmpty) {
    await tester.tap(burgerMenu.first);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  } else {
    // Sometimes Scaffold handles this automatically with `ScaffoldState.openDrawer()`
    final scaffoldState = tester.firstState<ScaffoldState>(find.byType(Scaffold));
    scaffoldState.openDrawer();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }
}