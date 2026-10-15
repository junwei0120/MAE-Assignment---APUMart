import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class BuyerOrderService {
  BuyerOrderService._();

  static Future<void> requestReturnRefund({
    required String orderId,
    required String requestType,
    required String reason,
  }) async {
    final buyer = FirebaseAuth.instance.currentUser;
    if (buyer == null) throw StateError('Sign in to request a return/refund.');
    if (!{'return', 'refund'}.contains(requestType)) {
      throw ArgumentError.value(requestType, 'requestType');
    }
    if (reason.trim().length < 10) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Please provide at least 10 characters.',
      );
    }

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['buyerId'] != buyer.uid) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled' ||
          data['paymentStatus'] != 'paid') {
        throw StateError('This order is not eligible for a return/refund.');
      }
      if (data['returnRequestStatus'] == 'pending' ||
          data['returnRequestStatus'] == 'approved') {
        throw StateError('A return/refund request is already active.');
      }

      final rawItems = data['items'];
      final items = rawItems is List
          ? rawItems.whereType<Map>().toList()
          : <Map>[];
      final legacyStatus = data['status']
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('_', ' ');
      final legacyOrderShipped =
          legacyStatus == 'shipped' || legacyStatus == 'to receive';
      final hasShippedItem = items.any(
        (item) => item['shippingStatus'] == 'to_receive',
      );
      if (data['status'] != 'collected' &&
          !hasShippedItem &&
          !legacyOrderShipped) {
        throw StateError(
          'Request a return/refund after the parcel has shipped.',
        );
      }

      transaction.update(order, {
        'returnRequestType': requestType,
        'returnRequestReason': reason.trim(),
        'returnRequestStatus': 'pending',
        'returnRequestedAt': FieldValue.serverTimestamp(),
        'returnReviewedBy': FieldValue.delete(),
        'returnReviewedAt': FieldValue.delete(),
      });
      OrderNotificationService.addToTransaction(
        transaction,
        userId: buyer.uid,
        title: 'Return/refund request sent',
        message: 'Your request for order $orderId was sent to the seller.',
        orderId: orderId,
      );
      final sellerIds = <String>{};
      final rawSellerIds = data['sellerIds'];
      if (rawSellerIds is List) {
        sellerIds.addAll(rawSellerIds.whereType<String>());
      }
      for (final item in items) {
        final sellerId = item['sellerId']?.toString() ?? '';
        if (sellerId.isNotEmpty) sellerIds.add(sellerId);
      }
      for (final sellerId in sellerIds) {
        OrderNotificationService.addToTransaction(
          transaction,
          userId: sellerId,
          title: 'New return/refund request',
          message: 'A buyer submitted a request for order $orderId.',
          orderId: orderId,
        );
      }
    });
  }

  static Future<void> cancelOrder(String orderId) async {
    final buyer = FirebaseAuth.instance.currentUser;
    if (buyer == null) throw StateError('Sign in to manage your orders.');

    final order = FirebaseFirestore.instance.collection('orders').doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['buyerId'] != buyer.uid) {
        throw StateError('Order not found.');
      }
      if (data['status'] == 'cancelled') return;
      if (data['status'] == 'collected' || data['paymentStatus'] == 'paid') {
        throw StateError('A paid or completed order cannot be cancelled here.');
      }
      final rawItems = data['items'];
      final alreadyShipping =
          rawItems is List &&
          rawItems.whereType<Map>().any(
            (item) => item['shippingStatus'] == 'to_ship',
          );
      if (alreadyShipping) {
        throw StateError('This order is already being prepared for shipment.');
      }

      final productReferences =
          <String, DocumentReference<Map<String, dynamic>>>{};
      final stockByVariant = <(String, int), int>{};
      if (data['stockDeducted'] == true && rawItems is List) {
        for (final rawItem in rawItems.whereType<Map>()) {
          final productId = rawItem['productId']?.toString() ?? '';
          if (productId.isEmpty) continue;
          final variantValue = rawItem['variantIndex'];
          final variantIndex = variantValue is num ? variantValue.toInt() : 0;
          final quantityValue = rawItem['quantity'];
          final quantity = quantityValue is num ? quantityValue.toInt() : 1;
          if (quantity < 1) continue;
          productReferences.putIfAbsent(
            productId,
            () => FirebaseFirestore.instance
                .collection('products')
                .doc(productId),
          );
          final key = (productId, variantIndex);
          stockByVariant.update(
            key,
            (current) => current + quantity,
            ifAbsent: () => quantity,
          );
        }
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
          throw StateError('Cannot restore stock for a missing product.');
        }
        final updatedData = updatedProducts.putIfAbsent(
          productId,
          () => Map<String, dynamic>.from(productData),
        );
        final rawAttributes = updatedData['attributes'];
        if (rawAttributes is List && rawAttributes.isNotEmpty) {
          if (variantIndex < 0 || variantIndex >= rawAttributes.length) {
            throw StateError(
              'Cannot restore stock for a missing product option.',
            );
          }
          final attributes = rawAttributes.map((rawAttribute) {
            if (rawAttribute is! Map) return rawAttribute;
            return Map<String, dynamic>.from(rawAttribute);
          }).toList();
          final attribute = attributes[variantIndex];
          if (attribute is! Map<String, dynamic>) {
            throw StateError('Cannot restore stock for a product option.');
          }
          final stockValue = attribute['stock'];
          final stock = stockValue is num ? stockValue.toInt() : 0;
          attribute['stock'] = stock + entry.value;
          updatedData['attributes'] = attributes;
          final totalStock = attributes.fold<int>(0, (total, raw) {
            if (raw is! Map || raw['stock'] is! num) return total;
            return total + (raw['stock'] as num).toInt();
          });
          updatedData['totalStock'] = totalStock;
          updatedData['isAvailable'] = totalStock > 0;
        } else {
          final stockValue = updatedData['totalStock'];
          final stock = stockValue is num ? stockValue.toInt() : 0;
          final restoredStock = stock + entry.value;
          updatedData['totalStock'] = restoredStock;
          updatedData['isAvailable'] = restoredStock > 0;
        }
      }

      transaction.update(order, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': buyer.uid,
        if (data['stockDeducted'] == true) 'stockDeducted': false,
      });
      for (final entry in updatedProducts.entries) {
        transaction.update(productReferences[entry.key]!, {
          ...entry.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
