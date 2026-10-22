import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class BuyerOrderService {
  BuyerOrderService._();

  static Future<void> requestReturnRefund({
    required String orderId,
    required String sellerId,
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
      if (data['status'] == 'cancelled' || sellerId.trim().isEmpty) {
        throw StateError('This order is not eligible for a return/refund.');
      }
      final rawPaymentStatuses = data['sellerPaymentStatuses'];
      final sellerPaymentStatus = rawPaymentStatuses is Map
          ? rawPaymentStatuses[sellerId]?.toString() ??
                (data['paymentStatus'] == 'paid' ? 'paid' : 'pending')
          : data['paymentStatus']?.toString() ?? 'pending';
      if (sellerPaymentStatus != 'paid') {
        throw StateError('This shop has not confirmed payment yet.');
      }
      final rawRequests = data['sellerReturnRequests'];
      final sellerRequests = rawRequests is Map
          ? Map<String, dynamic>.from(rawRequests)
          : <String, dynamic>{};
      final existingRequest = sellerRequests[sellerId];
      final existingStatus = existingRequest is Map
          ? existingRequest['status']?.toString()
          : null;
      if (existingStatus == 'pending' || existingStatus == 'approved') {
        throw StateError('A return/refund request is already active.');
      }

      final rawItems = data['items'];
      final items = rawItems is List
          ? rawItems.whereType<Map>().toList()
          : <Map>[];
      final sellerItems = items
          .where((item) => item['sellerId'] == sellerId)
          .toList();
      if (sellerItems.isEmpty) {
        throw StateError('This order does not contain products from this shop.');
      }
      final legacyStatus = data['status']
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('_', ' ');
      final legacyOrderShipped =
          legacyStatus == 'shipped' || legacyStatus == 'to receive';
      final hasShippedItem = sellerItems.any(
        (item) => item['shippingStatus'] == 'to_receive',
      );
      if (data['status'] != 'collected' &&
          !hasShippedItem &&
          !legacyOrderShipped) {
        throw StateError(
          'Request a return/refund after the parcel has shipped.',
        );
      }

      sellerRequests[sellerId] = {
        'type': requestType,
        'reason': reason.trim(),
        'status': 'pending',
        'requestedAt': Timestamp.now(),
      };
      transaction.update(order, {'sellerReturnRequests': sellerRequests});
      OrderNotificationService.addToTransaction(
        transaction,
        userId: sellerId,
        title: 'Return/refund request sent',
        message: 'A buyer requested a return/refund for order $orderId.',
        orderId: orderId,
      );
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
      final rawSellerStatuses = data['sellerPaymentStatuses'];
      final hasConfirmedSeller = rawSellerStatuses is Map
          ? rawSellerStatuses.values.any((status) => status == 'paid')
          : data['paymentStatus'] == 'paid';
      if (data['status'] == 'collected' || hasConfirmedSeller) {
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
      final salesByProduct = <String, int>{};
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
          if (data['salesCounted'] == true) {
            salesByProduct.update(
              productId,
              (current) => current + quantity,
              ifAbsent: () => quantity,
            );
          }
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
      for (final entry in salesByProduct.entries) {
        final updatedData = updatedProducts[entry.key]!;
        final currentSales = updatedData['sales'];
        final sales = currentSales is num ? currentSales.toInt() : 0;
        updatedData['sales'] = sales > entry.value ? sales - entry.value : 0;
      }

      transaction.update(order, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': buyer.uid,
        if (data['stockDeducted'] == true) 'stockDeducted': false,
        if (data['salesCounted'] == true) 'salesCounted': false,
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
