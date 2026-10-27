import 'package:apumart/views/buyer/user_home_page.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Buyer home categories', () {
    test('maps a Firestore category and derives its emoji', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('category').doc('books-id').set({
        'category': 'Books',
      });

      final snapshot = await firestore.collection('category').get();
      final category = Category.fromFirestore(snapshot.docs.single);

      expect(category.id, 'books-id');
      expect(category.name, 'Books');
      expect(category.emoji, '📚');
    });

    test('uses the document ID when the category name is missing', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('category').doc('Electronics').set({});

      final snapshot = await firestore.collection('category').get();
      final category = Category.fromFirestore(snapshot.docs.single);

      expect(category.name, 'Electronics');
      expect(category.emoji, '📱');
    });
  });

  group('Buyer home price formatting', () {
    test('formats prices with two decimal places and the RM prefix', () {
      expect(money(12), 'RM 12.00');
      expect(money(5.5), 'RM 5.50');
      expect(money(0), 'RM 0.00');
    });
  });
}
