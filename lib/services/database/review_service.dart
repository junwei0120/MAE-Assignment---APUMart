import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class ReviewService {
  ReviewService._();

  static CollectionReference<Map<String, dynamic>> _orders() =>
      FirebaseFirestore.instance.collection('orders');

  static Future<void> markOrderCollected(String orderId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to update your order.');

    final order = _orders().doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['buyerId'] != user.uid) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled') {
        throw StateError('A cancelled order cannot be collected.');
      }
      if (data['status'] == 'collected') return;
      if (data['returnRequestType'] == 'refund' &&
          (data['returnRequestStatus'] == 'pending' ||
              data['returnRequestStatus'] == 'approved')) {
        throw StateError(
          'This order has an active refund request and cannot be confirmed received.',
        );
      }
      if (data['paymentStatus'] != 'paid') {
        throw StateError('Confirm receipt only after payment is confirmed.');
      }
      final rawItems = data['items'];
      final legacyStatus = data['status']
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('_', ' ');
      final legacyOrderShipped =
          legacyStatus == 'shipped' || legacyStatus == 'to receive';
      final allReadyToShip =
          rawItems is List &&
          rawItems.isNotEmpty &&
          rawItems.whereType<Map>().every(
            (item) =>
                item['shippingStatus'] == 'to_receive' || legacyOrderShipped,
          );
      if (!allReadyToShip) {
        throw StateError('The seller has not shipped all items yet.');
      }
      transaction.update(order, {
        if (legacyOrderShipped)
          'items': rawItems.map((rawItem) {
            if (rawItem is! Map) return rawItem;
            final item = Map<String, dynamic>.from(rawItem);
            item['shippingStatus'] = 'to_receive';
            return item;
          }).toList(),
        'status': 'collected',
        'collectedAt': FieldValue.serverTimestamp(),
      });
      final sellerIds = data['sellerIds'];
      if (sellerIds is List) {
        for (final sellerId in sellerIds.whereType<String>().toSet()) {
          OrderNotificationService.addToTransaction(
            transaction,
            userId: sellerId,
            title: 'Buyer confirmed receipt',
            message: 'The buyer confirmed receipt of order $orderId.',
            orderId: orderId,
          );
        }
      }
    });
  }

  static Future<void> submitReview({
    required String orderId,
    required String productId,
    required String productTitle,
    required int rating,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to write a review.');
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'Must be between 1 and 5.');
    }
    if (comment.trim().isEmpty) {
      throw ArgumentError.value(comment, 'comment', 'Comment cannot be empty.');
    }

    final firestore = FirebaseFirestore.instance;
    final order = _orders().doc(orderId);
    final reviewId = '${orderId}_${user.uid}_$productId';
    final review = firestore
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .doc(reviewId);

    await firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(order);
      final reviewSnapshot = await transaction.get(review);
      final orderData = orderSnapshot.data();
      if (!orderSnapshot.exists || orderData == null) {
        throw StateError('Order not found.');
      }
      if (orderData['buyerId'] != user.uid) {
        throw StateError('Only the buyer can review this order.');
      }
      if (orderData['status'] != 'collected') {
        throw StateError('Complete receipt of the order before reviewing.');
      }

      final rawItems = orderData['items'];
      final orderContainsProduct =
          rawItems is List &&
          rawItems.any((item) {
            return item is Map && item['productId']?.toString() == productId;
          });
      if (!orderContainsProduct) {
        throw StateError('This product is not part of the selected order.');
      }
      if (reviewSnapshot.exists) {
        throw StateError(
          'You have already reviewed this product for this order.',
        );
      }

      transaction.set(review, {
        'reviewId': reviewId,
        'orderId': orderId,
        'productId': productId,
        'productTitle': productTitle,
        'userId': user.uid,
        'userName': user.displayName ?? user.email ?? 'APUMart user',
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
