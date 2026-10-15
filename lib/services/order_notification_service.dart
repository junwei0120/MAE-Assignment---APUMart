import 'package:cloud_firestore/cloud_firestore.dart';

class OrderNotificationService {
  OrderNotificationService._();

  static void addToTransaction(
    Transaction transaction, {
    required String userId,
    required String title,
    required String message,
    required String orderId,
  }) {
    if (userId.isEmpty) return;
    final notification = FirebaseFirestore.instance
        .collection('notification')
        .doc(userId)
        .collection('items')
        .doc();
    transaction.set(notification, {
      'uid': userId,
      'title': title,
      'message': message,
      'type': 'order',
      'orderId': orderId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
