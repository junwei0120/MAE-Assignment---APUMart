import 'package:apumart/views/seller/seller_home_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: '123',
          appId: '123',
          messagingSenderId: '123',
          projectId: '123',
        ),
      );
    }
  });

  group('Seller home', () {
    testWidgets('prompts unauthenticated users to sign in', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ShomePage(onViewOrders: () {}, onManageProducts: () {}),
        ),
      );

      expect(
        find.text('Sign in to view your seller dashboard.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
