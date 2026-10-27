import 'package:apumart/widgets/user_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('buyer navigation opens each destination', (tester) async {
    await tester.pumpWidget(const _BuyerNavigationHarness());

    expect(find.text('Buyer tab 0'), findsOneWidget);

    final destinations = <IconData, String>{
      Icons.message_outlined: 'Buyer tab 1',
      Icons.favorite_border_outlined: 'Buyer tab 2',
      Icons.shopping_cart: 'Buyer tab 3',
      Icons.person: 'Buyer tab 4',
      Icons.home_outlined: 'Buyer tab 0',
    };

    for (final destination in destinations.entries) {
      await tester.tap(find.byIcon(destination.key));
      await tester.pumpAndSettle();

      expect(find.text(destination.value), findsOneWidget);
    }
  });
}

class _BuyerNavigationHarness extends StatefulWidget {
  const _BuyerNavigationHarness();

  @override
  State<_BuyerNavigationHarness> createState() =>
      _BuyerNavigationHarnessState();
}

class _BuyerNavigationHarnessState extends State<_BuyerNavigationHarness> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Buyer tab $_currentIndex')),
        bottomNavigationBar: NavigationBarPage(
          currentIndex: _currentIndex,
          favoriteCount: 0,
          messageCount: 0,
          cartCount: 0,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
        ),
      ),
    );
  }
}
