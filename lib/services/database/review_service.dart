import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class ReviewService {
  ReviewService._();

  static CollectionReference<Map<String, dynamic>> _orders() =>
      FirebaseFirestore.instance.collection('orders');

  static Future<void> markOrderCollected(
    String orderId,
    String sellerId,
  ) async {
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
      final rawSellerRequests = data['sellerReturnRequests'];
      final rawSellerRequest = rawSellerRequests is Map
          ? rawSellerRequests[sellerId]
          : null;
      final hasActiveSellerRefund =
          rawSellerRequest is Map &&
          rawSellerRequest['type'] == 'refund' &&
          (rawSellerRequest['status'] == 'pending' ||
              rawSellerRequest['status'] == 'approved');
      final rawSellerIds = data['sellerIds'];
      final legacyRequestBelongsToSeller =
          data['sellerId'] == sellerId ||
          (rawSellerIds is List &&
              rawSellerIds.length == 1 &&
              rawSellerIds.first == sellerId);
      final hasActiveLegacyRefund =
          legacyRequestBelongsToSeller &&
          data['returnRequestType'] == 'refund' &&
          (data['returnRequestStatus'] == 'pending' ||
              data['returnRequestStatus'] == 'approved');
      if (hasActiveSellerRefund || hasActiveLegacyRefund) {
        throw StateError(
          'This order has an active refund request and cannot be confirmed received.',
        );
      }
      final rawSellerStatuses = data['sellerPaymentStatuses'];
      final sellerPaymentStatus = rawSellerStatuses is Map
          ? rawSellerStatuses[sellerId]?.toString() ??
                (data['paymentStatus'] == 'paid' ? 'paid' : 'pending')
          : data['paymentStatus']?.toString() ?? 'pending';
      if (sellerPaymentStatus != 'paid') {
        throw StateError('This shop has not confirmed payment.');
      }
      final rawItems = data['items'];
      if (rawItems is! List) throw StateError('Order has no items.');
      final sellerItems = rawItems.whereType<Map>().where(
        (item) => item['sellerId'] == sellerId,
      );
      final itemsToReceive = sellerItems.toList();
      if (itemsToReceive.isEmpty) {
        throw StateError('This order does not contain this shop’s products.');
      }
      final legacyStatus = data['status']
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('_', ' ');
      final legacyOrderShipped =
          legacyStatus == 'shipped' || legacyStatus == 'to receive';
      final allReadyToShip = itemsToReceive.every(
        (item) => item['shippingStatus'] == 'to_receive' || legacyOrderShipped,
      );
      if (!allReadyToShip) {
        throw StateError('The seller has not shipped all items yet.');
      }
      final rawOrderStatuses = data['sellerOrderStatuses'];
      final sellerOrderStatuses = rawOrderStatuses is Map
          ? Map<String, dynamic>.from(rawOrderStatuses)
          : <String, dynamic>{};
      sellerOrderStatuses[sellerId] = 'completed';
      final rawOrderSellerIds = data['sellerIds'];
      final sellerIds = rawOrderSellerIds is List
          ? rawOrderSellerIds.whereType<String>().toSet()
          : rawItems
                .whereType<Map>()
                .map((item) => item['sellerId']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toSet();
      final allSellersCompleted = sellerIds.every(
        (id) => sellerOrderStatuses[id] == 'completed',
      );
      transaction.update(order, {
        'sellerOrderStatuses': sellerOrderStatuses,
        if (allSellersCompleted) ...{
          'status': 'collected',
          'collectedAt': FieldValue.serverTimestamp(),
        },
        if (legacyOrderShipped)
          'items': rawItems.map((rawItem) {
            if (rawItem is! Map) return rawItem;
            final item = Map<String, dynamic>.from(rawItem);
            if (item['sellerId'] == sellerId) {
              item['shippingStatus'] = 'to_receive';
            }
            return item;
          }).toList(),
      });
      OrderNotificationService.addToTransaction(
        transaction,
        userId: sellerId,
        title: 'Buyer confirmed receipt',
        message: 'The buyer confirmed receipt of order $orderId.',
        orderId: orderId,
      );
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

      final rawItems = orderData['items'];
      Map? orderItem;
      if (rawItems is List) {
        for (final item in rawItems.whereType<Map>()) {
          if (item['productId']?.toString() == productId) {
            orderItem = item;
            break;
          }
        }
      }
      if (orderItem == null) {
        throw StateError('This product is not part of the selected order.');
      }
      final sellerId = orderItem['sellerId']?.toString() ?? '';
      final rawSellerOrderStatuses = orderData['sellerOrderStatuses'];
      final sellerIsCompleted = rawSellerOrderStatuses is Map
          ? rawSellerOrderStatuses[sellerId] == 'completed'
          : orderData['status'] == 'collected';
      if (!sellerIsCompleted) {
        throw StateError(
          'Confirm receipt of this shop’s order before reviewing.',
        );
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
