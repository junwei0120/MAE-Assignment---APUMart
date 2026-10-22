import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class SellerOrderService {
  SellerOrderService._();

  static String paymentStatusForSeller(
    Map<String, dynamic> orderData,
    String sellerId,
  ) {
    final rawStatuses = orderData['sellerPaymentStatuses'];
    if (rawStatuses is Map) {
      return rawStatuses[sellerId]?.toString() ??
          (orderData['paymentStatus'] == 'paid' ? 'paid' : 'pending');
    }
    return orderData['paymentStatus']?.toString() ?? 'pending';
  }

  static String orderStatusForSeller(
    Map<String, dynamic> orderData,
    String sellerId,
  ) {
    if (orderData['status'] == 'cancelled') return 'cancelled';
    if (orderData['status'] == 'collected') return 'completed';
    final rawStatuses = orderData['sellerOrderStatuses'];
    if (rawStatuses is Map && rawStatuses[sellerId] != null) {
      return rawStatuses[sellerId].toString();
    }
    if (paymentStatusForSeller(orderData, sellerId) != 'paid') {
      return 'to_pay';
    }
    final legacyStatus = orderData['status']
        ?.toString()
        .trim()
        .toLowerCase()
        .replaceAll('_', ' ');
    if (legacyStatus == 'shipped' || legacyStatus == 'to receive') {
      return 'to_receive';
    }
    if (legacyStatus == 'ready for ship' ||
        legacyStatus == 'ready to ship' ||
        legacyStatus == 'to ship') {
      return 'to_ship';
    }
    final rawItems = orderData['items'];
    final sellerItems = rawItems is List
        ? rawItems.whereType<Map>().where(
            (item) => item['sellerId'] == sellerId,
          )
        : <Map>[];
    final items = sellerItems.toList();
    if (items.isNotEmpty &&
        items.every((item) => item['shippingStatus'] == 'to_receive')) {
      return 'to_receive';
    }
    return 'to_ship';
  }

  static Future<void> reviewReturnRefundRequest({
    required String orderId,
    required String decision,
  }) async {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) throw StateError('Sign in to manage seller orders.');
    if (!{'approved', 'rejected'}.contains(decision)) {
      throw ArgumentError.value(decision, 'decision');
    }

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order not found.');
      }
      final rawRequests = data['sellerReturnRequests'];
      final sellerRequests = rawRequests is Map
          ? Map<String, dynamic>.from(rawRequests)
          : <String, dynamic>{};
      final rawRequest = sellerRequests[seller.uid];
      final sellerRequest = rawRequest is Map
          ? Map<String, dynamic>.from(rawRequest)
          : null;
      final legacyRequestApplies =
          sellerRequest == null &&
          data['returnRequestStatus'] == 'pending' &&
          data['sellerId'] == seller.uid;
      if (sellerRequest?['status'] != 'pending' && !legacyRequestApplies) {
        throw StateError('There is no pending return/refund request.');
      }
      final rawItems = data['items'];
      final sellerOwnsItem =
          rawItems is List &&
          rawItems.whereType<Map>().any(
            (item) => item['sellerId'] == seller.uid,
          );
      if (!sellerOwnsItem) {
        throw StateError('This order does not contain your products.');
      }

      final requestUpdate = sellerRequest != null
          ? {
              'sellerReturnRequests': {
                ...sellerRequests,
                seller.uid: {
                  ...sellerRequest,
                  'status': decision,
                  'reviewedBy': seller.uid,
                  'reviewedAt': Timestamp.now(),
                },
              },
            }
          : {
              'returnRequestStatus': decision,
              'returnReviewedBy': seller.uid,
              'returnReviewedAt': FieldValue.serverTimestamp(),
            };
      transaction.update(order, requestUpdate);
      final buyerId = data['buyerId']?.toString() ?? '';
      OrderNotificationService.addToTransaction(
        transaction,
        userId: buyerId,
        title:
            'Return/refund request ${decision == 'approved' ? 'approved' : 'rejected'}',
        message:
            'The seller ${decision == 'approved' ? 'approved' : 'rejected'} your request for order $orderId.',
        orderId: orderId,
      );
    });
  }

  static Future<void> markRefundCompleted(String orderId) async {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) throw StateError('Sign in to manage seller orders.');

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order not found.');
      }
      final rawRequests = data['sellerReturnRequests'];
      final sellerRequests = rawRequests is Map
          ? Map<String, dynamic>.from(rawRequests)
          : <String, dynamic>{};
      final rawSellerRequest = sellerRequests[seller.uid];
      final sellerRequest = rawSellerRequest is Map
          ? Map<String, dynamic>.from(rawSellerRequest)
          : null;
      final legacyRequestApplies =
          sellerRequest == null &&
          data['returnRequestType'] == 'refund' &&
          data['returnRequestStatus'] == 'approved' &&
          (data['sellerIds'] is! List ||
              (data['sellerIds'] as List).length == 1);
      if (sellerRequest == null && !legacyRequestApplies) {
        throw StateError('There is no refund request for this shop.');
      }
      final requestType = sellerRequest?['type'] ??
          (legacyRequestApplies ? data['returnRequestType'] : null);
      final requestStatus = sellerRequest?['status'] ??
          (legacyRequestApplies ? data['returnRequestStatus'] : null);
      if (requestType != 'refund' || requestStatus != 'approved') {
        throw StateError('Approve this shop’s refund request first.');
      }

      if (sellerRequest != null) {
        sellerRequests[seller.uid] = {
          ...sellerRequest,
          'status': 'refunded',
          'refundCompletedBy': seller.uid,
          'refundCompletedAt': Timestamp.now(),
        };
        transaction.update(order, {'sellerReturnRequests': sellerRequests});
      } else {
        transaction.update(order, {
          'returnRequestStatus': 'refunded',
          'returnRefundedBy': seller.uid,
          'returnRefundedAt': FieldValue.serverTimestamp(),
        });
      }
      final buyerId = data['buyerId']?.toString() ?? '';
      OrderNotificationService.addToTransaction(
        transaction,
        userId: buyerId,
        title: 'Refund completed',
        message: 'The seller completed your refund for order $orderId.',
        orderId: orderId,
      );
    });
  }

  static Future<void> confirmPaymentReceived(String orderId) async {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) throw StateError('Sign in to manage seller orders.');

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled') {
        throw StateError('This order has been cancelled.');
      }
      final rawSellerStatuses = data['sellerPaymentStatuses'];
      final sellerStatuses = rawSellerStatuses is Map
          ? Map<String, dynamic>.from(rawSellerStatuses)
          : <String, dynamic>{};
      final sellerPaymentStatus = paymentStatusForSeller(data, seller.uid);
      if (sellerPaymentStatus == 'paid') {
        throw StateError('This order is already marked as paid.');
      }
      final rawItems = data['items'];
      if (rawItems is! List) throw StateError('Order has no items.');
      var foundSellerItems = false;
      final stockByVariant = <(String, int), int>{};
      final sellerOrderStatuses = data['sellerOrderStatuses'] is Map
          ? Map<String, dynamic>.from(data['sellerOrderStatuses'] as Map)
          : <String, dynamic>{};
      final updatedItems = rawItems.map((rawItem) {
        if (rawItem is! Map) return rawItem;
        final item = Map<String, dynamic>.from(rawItem);
        final productId = item['productId']?.toString() ?? '';
        final variantValue = item['variantIndex'];
        final variantIndex = variantValue is num ? variantValue.toInt() : 0;
        final quantityValue = item['quantity'];
        final quantity = quantityValue is num ? quantityValue.toInt() : 1;
        if (item['sellerId'] == seller.uid) {
          foundSellerItems = true;
          if (item['shippingStatus'] == 'to_receive') {
            throw StateError('This package has already been shipped.');
          }
          if (productId.isEmpty) {
            throw StateError('An order item is missing its product ID.');
          }
          if (item['stockDeducted'] != true) {
            if (quantity > 0) {
              final key = (productId, variantIndex);
              stockByVariant.update(
                key,
                (current) => current + quantity,
                ifAbsent: () => quantity,
              );
            }
            item['stockDeducted'] = true;
          }
          item['shippingStatus'] = 'to_ship';
          item['readyToShipAt'] = Timestamp.now();
        }
        return item;
      }).toList();
      if (!foundSellerItems) {
        throw StateError('This order does not contain your products.');
      }
      final allStockDeducted = updatedItems.whereType<Map>().every(
        (item) => item['stockDeducted'] == true,
      );
      sellerStatuses[seller.uid] = 'paid';
      sellerOrderStatuses[seller.uid] = 'to_ship';
      final rawSellerIds = data['sellerIds'];
      final sellerIds = rawSellerIds is List
          ? rawSellerIds.whereType<String>().toSet()
          : rawItems
                .whereType<Map>()
                .map((item) => item['sellerId']?.toString() ?? '')
                .where((sellerId) => sellerId.isNotEmpty)
                .toSet();
      final allSellersPaid = sellerIds.every((sellerId) {
        return sellerStatuses[sellerId] == 'paid' ||
            (sellerStatuses[sellerId] == null &&
                data['paymentStatus'] == 'paid');
      });

      final productReferences =
          <String, DocumentReference<Map<String, dynamic>>>{};
      for (final key in stockByVariant.keys) {
        productReferences.putIfAbsent(
          key.$1,
          () => FirebaseFirestore.instance.collection('products').doc(key.$1),
        );
      }
      final productSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in productReferences.entries) {
        productSnapshots[entry.key] = await transaction.get(entry.value);
      }

      final updatedProducts = <String, Map<String, dynamic>>{};
      for (final entry in stockByVariant.entries) {
        final (productId, variantIndex) = entry.key;
        final productSnapshot = productSnapshots[productId]!;
        final productData = productSnapshot.data();
        if (!productSnapshot.exists || productData == null) {
          throw StateError('Cannot verify stock for a product in this order.');
        }
        final updatedData = updatedProducts.putIfAbsent(
          productId,
          () => Map<String, dynamic>.from(productData),
        );
        final rawAttributes = updatedData['attributes'];
        if (rawAttributes is List && rawAttributes.isNotEmpty) {
          if (variantIndex < 0 || variantIndex >= rawAttributes.length) {
            throw StateError('Cannot find a product option for this order.');
          }
          final attributes = rawAttributes.map((rawAttribute) {
            if (rawAttribute is! Map) return rawAttribute;
            return Map<String, dynamic>.from(rawAttribute);
          }).toList();
          final attribute = attributes[variantIndex];
          if (attribute is! Map<String, dynamic>) {
            throw StateError('Cannot verify stock for a product option.');
          }
          final availableValue = attribute['stock'];
          final available = availableValue is num ? availableValue.toInt() : 0;
          if (entry.value > available) {
            throw StateError(
              'Only $available item(s) remain for this product option.',
            );
          }
          attribute['stock'] = available - entry.value;
          updatedData['attributes'] = attributes;
          final totalStock = attributes.fold<int>(0, (total, raw) {
            if (raw is! Map || raw['stock'] is! num) return total;
            return total + (raw['stock'] as num).toInt();
          });
          updatedData['totalStock'] = totalStock;
          updatedData['isAvailable'] = totalStock > 0;
        } else {
          final availableValue = updatedData['totalStock'];
          final available = availableValue is num ? availableValue.toInt() : 0;
          if (entry.value > available) {
            throw StateError('Only $available item(s) remain in stock.');
          }
          final remaining = available - entry.value;
          updatedData['totalStock'] = remaining;
          updatedData['isAvailable'] = remaining > 0;
        }
      }

      transaction.update(order, {
        'items': updatedItems,
        'sellerPaymentStatuses': sellerStatuses,
        'sellerOrderStatuses': sellerOrderStatuses,
        'paymentStatus': allSellersPaid ? 'paid' : 'pending',
        'paidAt': FieldValue.serverTimestamp(),
        'paymentConfirmedBy': seller.uid,
        'paymentConfirmedAt': FieldValue.serverTimestamp(),
        'paymentConfirmationMethod': 'seller_manual',
        'stockDeducted': allStockDeducted,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final buyerId = data['buyerId']?.toString() ?? '';
      OrderNotificationService.addToTransaction(
        transaction,
        userId: buyerId,
        title: 'Payment confirmed',
        message: 'The seller confirmed payment for order $orderId.',
        orderId: orderId,
      );
      for (final entry in updatedProducts.entries) {
        transaction.update(productReferences[entry.key]!, {
          ...entry.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  static Future<void> markReadyToShip(String orderId) async {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) throw StateError('Sign in to manage seller orders.');

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled') {
        throw StateError('This order has been cancelled.');
      }
      final sellerPaymentStatus = paymentStatusForSeller(data, seller.uid);
      if (sellerPaymentStatus != 'paid') {
        throw StateError('This order cannot ship until payment is confirmed.');
      }

      final rawItems = data['items'];
      if (rawItems is! List) throw StateError('Order has no items.');
      var foundSellerItems = false;
      final updatedItems = rawItems.map((rawItem) {
        if (rawItem is! Map) return rawItem;
        final item = Map<String, dynamic>.from(rawItem);
        if (item['sellerId'] == seller.uid) {
          foundSellerItems = true;
          if (item['shippingStatus'] == 'to_receive') {
            throw StateError('This package has already been shipped.');
          }
          item['shippingStatus'] = 'to_ship';
        }
        return item;
      }).toList();

      if (!foundSellerItems) {
        throw StateError('This order does not contain your products.');
      }
      final rawSellerOrderStatuses = data['sellerOrderStatuses'];
      final sellerOrderStatuses = rawSellerOrderStatuses is Map
          ? Map<String, dynamic>.from(rawSellerOrderStatuses)
          : <String, dynamic>{};
      sellerOrderStatuses[seller.uid] = 'to_ship';
      transaction.update(order, {
        'items': updatedItems,
        'sellerOrderStatuses': sellerOrderStatuses,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> markShipped(String orderId) async {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) throw StateError('Sign in to manage seller orders.');

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled') {
        throw StateError('This order has been cancelled.');
      }
      final sellerPaymentStatus = paymentStatusForSeller(data, seller.uid);
      if (sellerPaymentStatus != 'paid') {
        throw StateError('Confirm payment before shipping this order.');
      }

      final rawItems = data['items'];
      if (rawItems is! List) throw StateError('Order has no items.');
      var foundSellerItems = false;
      final updatedItems = rawItems.map((rawItem) {
        if (rawItem is! Map) return rawItem;
        final item = Map<String, dynamic>.from(rawItem);
        if (item['sellerId'] == seller.uid) {
          foundSellerItems = true;
          if (item['shippingStatus'] != 'to_ship') {
            throw StateError('Mark the package ready to ship first.');
          }
          item['shippingStatus'] = 'to_receive';
          item['shippedAt'] = Timestamp.now();
        }
        return item;
      }).toList();

      if (!foundSellerItems) {
        throw StateError('This order does not contain your products.');
      }
      final rawSellerOrderStatuses = data['sellerOrderStatuses'];
      final sellerOrderStatuses = rawSellerOrderStatuses is Map
          ? Map<String, dynamic>.from(rawSellerOrderStatuses)
          : <String, dynamic>{};
      sellerOrderStatuses[seller.uid] = 'to_receive';
      transaction.update(order, {
        'items': updatedItems,
        'sellerOrderStatuses': sellerOrderStatuses,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final buyerId = data['buyerId']?.toString() ?? '';
      OrderNotificationService.addToTransaction(
        transaction,
        userId: buyerId,
        title: 'Your order has shipped',
        message: 'The seller marked order $orderId as shipped.',
        orderId: orderId,
      );
    });
  }
}
