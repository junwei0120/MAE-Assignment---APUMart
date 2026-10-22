import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apumart/services/notification/order_notification_service.dart';

class CartService {
  CartService._();

  static CollectionReference<Map<String, dynamic>> _cartForUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to use your cart.');
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('cart');
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watchItems() {
    try {
      return _cartForUser().snapshots();
    } on StateError catch (error, stackTrace) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.error(
        error,
        stackTrace,
      );
    }
  }

  static Future<void> addItem({
    required String productId,
    required String title,
    required String imageUrl,
    required String seller,
    required String sellerId,
    required String variant,
    required int variantIndex,
    required double price,
    required int stock,
    int quantityToAdd = 1,
  }) async {
    if (quantityToAdd < 1) {
      throw ArgumentError.value(
        quantityToAdd,
        'quantityToAdd',
        'Must be greater than zero.',
      );
    }
    if (stock < 1) throw StateError('This option is out of stock.');

    final item = _cartForUser().doc('${productId}_$variantIndex');
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(item);
      final quantity = snapshot.data()?['quantity'];
      final currentQuantity = quantity is num ? quantity.toInt() : 0;
      if (currentQuantity + quantityToAdd > stock) {
        final remainingStock = stock > currentQuantity
            ? stock - currentQuantity
            : 0;
        throw StateError('Only $remainingStock more item(s) are available.');
      }

      transaction.set(item, {
        'productId': productId,
        'productName': title,
        'title': title,
        'imageUrl': imageUrl,
        'seller': seller,
        'sellerId': sellerId,
        'variant': variant,
        'variantIndex': variantIndex,
        'price': price,
        'quantity': currentQuantity + quantityToAdd,
        'stock': stock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> setQuantity(String itemId, int quantity) async {
    final item = _cartForUser().doc(itemId);
    if (quantity < 1) {
      await item.delete();
      return;
    }

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(item);
      if (!snapshot.exists) return;
      final stockValue = snapshot.data()?['stock'];
      final stock = stockValue is num ? stockValue.toInt() : 0;
      if (quantity > stock) {
        throw StateError('Only $stock item(s) are currently available.');
      }
      transaction.update(item, {
        'quantity': quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> removeItem(String itemId) =>
      _cartForUser().doc(itemId).delete();

  static Future<void> clearItems() async {
    final items = await _cartForUser().get();
    final batch = FirebaseFirestore.instance.batch();
    for (final item in items.docs) {
      batch.delete(item.reference);
    }
    await batch.commit();
  }

  static Future<String> placeOrder({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> items,
    required String address,
    required String shippingMethod,
    required double shippingFee,
    required String paymentMethod,
  }) async {
    if (items.isEmpty) throw StateError('Select at least one cart item.');
    if (address.trim().isEmpty) throw StateError('Enter a delivery address.');

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to place an order.');

    final firestore = FirebaseFirestore.instance;
    final order = firestore.collection('orders').doc();
    final productReferences =
        <String, DocumentReference<Map<String, dynamic>>>{};
    final cartItems = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    final orderItems = items.map((item) {
      final data = item.data();
      final productId = data['productId']?.toString() ?? '';
      if (productId.isEmpty) {
        throw StateError('A cart item is missing its product.');
      }
      productReferences.putIfAbsent(
        productId,
        () => firestore.collection('products').doc(productId),
      );
      cartItems.add(item);
      return <String, dynamic>{
        'cartItemId': item.id,
        'productId': productId,
        'productName':
            data['productName']?.toString() ??
            data['title']?.toString() ??
            'Product',
        'title':
            data['productName']?.toString() ??
            data['title']?.toString() ??
            'Product',
        'imageUrl': data['imageUrl']?.toString() ?? '',
        'seller': data['seller']?.toString() ?? 'Campus seller',
        'sellerId': data['sellerId']?.toString() ?? '',
        'variant': data['variant']?.toString() ?? 'Standard',
        'variantIndex': data['variantIndex'] is num
            ? (data['variantIndex'] as num).toInt()
            : 0,
        'price': data['price'] is num ? (data['price'] as num).toDouble() : 0.0,
        'quantity': data['quantity'] is num
            ? (data['quantity'] as num).toInt()
            : 1,
        'shippingStatus': 'processing',
        'stockDeducted': true,
      };
    }).toList();
    final sellerIds = orderItems
        .map((item) => item['sellerId'] as String)
        .where((sellerId) => sellerId.isNotEmpty)
        .toSet()
        .toList();
    final sellerNames = <String, String>{};
    for (final sellerId in sellerIds) {
      final sellerSnapshot = await firestore
          .collection('sellers')
          .doc(sellerId)
          .get();
      final sellerData = sellerSnapshot.data();
      final shopName = sellerData?['shopName']?.toString().trim() ?? '';
      if (shopName.isNotEmpty) sellerNames[sellerId] = shopName;
    }
    for (final item in orderItems) {
      final sellerId = item['sellerId'] as String;
      final storedSellerName = item['seller']?.toString().trim() ?? '';
      item['seller'] =
          sellerNames[sellerId] ??
          (storedSellerName.isEmpty || storedSellerName == 'Seller'
              ? 'Campus seller'
              : storedSellerName);
    }
    final subtotal = orderItems.fold<double>(0, (total, item) {
      return total + (item['price'] as double) * (item['quantity'] as int);
    });

    final stockByVariant = <(String, int), int>{};
    final salesByProduct = <String, int>{};
    for (final item in orderItems) {
      final key = (item['productId'] as String, item['variantIndex'] as int);
      final productId = item['productId'] as String;
      final quantity = item['quantity'] as int;
      stockByVariant.update(
        key,
        (current) => current + quantity,
        ifAbsent: () => quantity,
      );
      salesByProduct.update(
        productId,
        (current) => current + quantity,
        ifAbsent: () => quantity,
      );
    }

    await firestore.runTransaction((transaction) async {
      final productSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in productReferences.entries) {
        productSnapshots[entry.key] = await transaction.get(entry.value);
      }
      final cartSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in cartItems) {
        cartSnapshots.add(await transaction.get(item.reference));
      }
      for (var index = 0; index < cartItems.length; index++) {
        final currentCartData = cartSnapshots[index].data();
        final expectedCartData = cartItems[index].data();
        if (!cartSnapshots[index].exists ||
            currentCartData == null ||
            currentCartData['productId'] != expectedCartData['productId'] ||
            currentCartData['variantIndex'] !=
                expectedCartData['variantIndex'] ||
            currentCartData['quantity'] != expectedCartData['quantity']) {
          throw StateError(
            'Your cart changed during checkout. Please review it and try again.',
          );
        }
      }

      final updatedProducts = <String, Map<String, dynamic>>{};
      for (final entry in stockByVariant.entries) {
        final (productId, variantIndex) = entry.key;
        final productSnapshot = productSnapshots[productId]!;
        final productData = productSnapshot.data();
        if (!productSnapshot.exists || productData == null) {
          throw StateError('A product in your cart is no longer available.');
        }

        final updatedData = updatedProducts.putIfAbsent(
          productId,
          () => Map<String, dynamic>.from(productData),
        );
        final rawAttributes = updatedData['attributes'];
        if (rawAttributes is List && rawAttributes.isNotEmpty) {
          if (variantIndex < 0 || variantIndex >= rawAttributes.length) {
            throw StateError(
              'A selected product option is no longer available.',
            );
          }
          final attributes = rawAttributes.map((rawAttribute) {
            if (rawAttribute is! Map) return rawAttribute;
            return Map<String, dynamic>.from(rawAttribute);
          }).toList();
          final attribute = attributes[variantIndex];
          if (attribute is! Map<String, dynamic>) {
            throw StateError('Could not verify stock for a selected option.');
          }
          final available = attribute['stock'];
          final currentStock = available is num ? available.toInt() : 0;
          if (entry.value > currentStock) {
            throw StateError(
              'Only $currentStock item(s) remain for '
              '${attribute['attributeItem']?.toString() ?? 'this option'}.',
            );
          }
          attribute['stock'] = currentStock - entry.value;
          updatedData['attributes'] = attributes;
          final totalStock = attributes.fold<int>(0, (total, raw) {
            if (raw is! Map || raw['stock'] is! num) return total;
            return total + (raw['stock'] as num).toInt();
          });
          updatedData['totalStock'] = totalStock;
          updatedData['isAvailable'] = totalStock > 0;
        } else {
          final available = updatedData['totalStock'];
          final currentStock = available is num ? available.toInt() : 0;
          if (entry.value > currentStock) {
            throw StateError('Only $currentStock item(s) remain in stock.');
          }
          final remaining = currentStock - entry.value;
          updatedData['totalStock'] = remaining;
          updatedData['isAvailable'] = remaining > 0;
        }
      }
      for (final entry in salesByProduct.entries) {
        final updatedData = updatedProducts[entry.key]!;
        final currentSales = updatedData['sales'];
        updatedData['sales'] =
            (currentSales is num ? currentSales.toInt() : 0) + entry.value;
      }

      transaction.set(order, {
        'orderId': order.id,
        'buyerId': user.uid,
        'buyerName': user.displayName ?? '',
        'buyerEmail': user.email ?? '',
        'sellerIds': sellerIds,
        'address': address.trim(),
        'shippingMethod': shippingMethod,
        'shippingFee': shippingFee,
        'paymentMethod': paymentMethod,
        'items': orderItems,
        'subtotal': subtotal,
        'total': subtotal + shippingFee,
        'status': 'pending',
        'paymentStatus': 'pending',
        'sellerPaymentStatuses': {
          for (final sellerId in sellerIds) sellerId: 'pending',
        },
        'sellerOrderStatuses': {
          for (final sellerId in sellerIds) sellerId: 'to_pay',
        },
        'stockDeducted': true,
        'salesCounted': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      OrderNotificationService.addToTransaction(
        transaction,
        userId: user.uid,
        title: 'Order placed',
        message: 'Your order ${order.id} has been placed.',
        orderId: order.id,
      );
      for (final sellerId in sellerIds) {
        OrderNotificationService.addToTransaction(
          transaction,
          userId: sellerId,
          title: 'New customer order',
          message: 'A new order ${order.id} is waiting for your review.',
          orderId: order.id,
        );
      }
      for (final entry in updatedProducts.entries) {
        transaction.update(productReferences[entry.key]!, {
          ...entry.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final item in cartItems) {
        transaction.delete(item.reference);
      }
    });
    return order.id;
  }
}
