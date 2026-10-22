import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:apumart/services/database/seller_order_service.dart';

class ShomePage extends StatelessWidget {
  const ShomePage({
    super.key,
    required this.onViewOrders,
    required this.onManageProducts,
  });

  final VoidCallback onViewOrders;
  final VoidCallback onManageProducts;

  @override
  Widget build(BuildContext context) {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view your seller dashboard.')),
      );
    }

    final products = FirebaseFirestore.instance
        .collection('products')
        .where('sellerId', isEqualTo: seller.uid)
        .snapshots();
    final orders = FirebaseFirestore.instance
        .collection('orders')
        .where('sellerIds', arrayContains: seller.uid)
        .snapshots();
    final sellerProfile = FirebaseFirestore.instance
        .collection('sellers')
        .doc(seller.uid)
        .snapshots();

    return Scaffold(
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: sellerProfile,
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return _DashboardMessage(
                'Could not load your shop profile: ${profileSnapshot.error}',
              );
            }
            final profile = profileSnapshot.data?.data();
            final shopName = profile?['shopName']?.toString().trim();
            final welcomeName = shopName == null || shopName.isEmpty
                ? 'Campus seller'
                : shopName;
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: products,
              builder: (context, productSnapshot) {
                if (productSnapshot.hasError) {
                  return _DashboardMessage(
                    'Could not load your products: ${productSnapshot.error}',
                  );
                }
                if (!productSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: orders,
                  builder: (context, orderSnapshot) {
                    if (orderSnapshot.hasError) {
                      return _DashboardMessage(
                        'Could not load your orders: ${orderSnapshot.error}',
                      );
                    }
                    if (!orderSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final productDocs = productSnapshot.data!.docs;
                    final orderDocs = orderSnapshot.data!.docs.toList()
                      ..sort((a, b) {
                        final aCreated = a.data()['createdAt'];
                        final bCreated = b.data()['createdAt'];
                        final aMillis = aCreated is Timestamp
                            ? aCreated.millisecondsSinceEpoch
                            : 0;
                        final bMillis = bCreated is Timestamp
                            ? bCreated.millisecondsSinceEpoch
                            : 0;
                        return bMillis.compareTo(aMillis);
                      });
                    final activeOrders = orderDocs.where((order) {
                      return order.data()['status'] != 'cancelled';
                    }).toList();
                    final pendingOrders = activeOrders.where((order) {
                      return SellerOrderService.paymentStatusForSeller(
                            order.data(),
                            seller.uid,
                          ) !=
                          'paid';
                    }).length;
                    final shippedOrders = activeOrders.where((order) {
                      final rawItems = order.data()['items'];
                      return rawItems is List &&
                          rawItems.whereType<Map>().any(
                            (item) =>
                                item['sellerId'] == seller.uid &&
                                item['shippingStatus'] == 'to_receive',
                          );
                    }).length;
                    final liveProducts = productDocs
                        .where(
                          (product) => product.data()['status'] == 'approved',
                        )
                        .length;
                    final revenue = activeOrders.fold<double>(0, (
                      total,
                      order,
                    ) {
                      if (SellerOrderService.paymentStatusForSeller(
                            order.data(),
                            seller.uid,
                          ) !=
                          'paid') {
                        return total;
                      }
                      final rawItems = order.data()['items'];
                      if (rawItems is! List) return total;
                      return total +
                          rawItems
                              .whereType<Map>()
                              .where((item) {
                                return item['sellerId'] == seller.uid;
                              })
                              .fold<double>(0, (itemTotal, item) {
                                final price = item['price'];
                                final quantity = item['quantity'];
                                return itemTotal +
                                    (price is num ? price.toDouble() : 0) *
                                        (quantity is num
                                            ? quantity.toInt()
                                            : 1);
                              });
                    });

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                      children: [
                        Text(
                          'Welcome back,',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          welcomeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 20),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.65,
                          children: [
                            _DashboardStat(
                              title: 'Customer orders',
                              value: activeOrders.length.toString(),
                              icon: Icons.receipt_long_outlined,
                              color: const Color(0xFF285E93),
                            ),
                            _DashboardStat(
                              title: 'Awaiting payment',
                              value: pendingOrders.toString(),
                              icon: Icons.pending_actions_outlined,
                              color: const Color(0xFFB87815),
                            ),
                            _DashboardStat(
                              title: 'Live products',
                              value: liveProducts.toString(),
                              icon: Icons.inventory_2_outlined,
                              color: const Color(0xFF39866D),
                            ),
                            _DashboardStat(
                              title: 'Sales total',
                              value: 'RM ${revenue.toStringAsFixed(2)}',
                              icon: Icons.trending_up_outlined,
                              color: const Color(0xFF8A55A2),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.local_shipping_outlined,
                              color: Color(0xFF285E93),
                            ),
                            title: const Text('Parcels in transit'),
                            subtitle: const Text(
                              'Orders you have marked as shipped',
                            ),
                            trailing: Text(
                              shippedOrders.toString(),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Recent orders',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            TextButton(
                              onPressed: onViewOrders,
                              child: const Text('View all'),
                            ),
                          ],
                        ),
                        if (activeOrders.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'New customer orders will appear here.',
                              ),
                            ),
                          )
                        else
                          for (final order in activeOrders.take(4))
                            _RecentOrder(
                              order: order,
                              sellerId: seller.uid,
                              onTap: onViewOrders,
                            ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: onManageProducts,
                          icon: const Icon(Icons.add_box_outlined),
                          label: const Text('Manage products'),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      
    );
  }
}

class _DashboardStat extends StatelessWidget {
  const _DashboardStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentOrder extends StatelessWidget {
  const _RecentOrder({
    required this.order,
    required this.sellerId,
    required this.onTap,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> order;
  final String sellerId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = order.data();
    final items = data['items'];
    final itemCount = items is List
        ? items
              .whereType<Map>()
              .where((item) => item['sellerId'] == sellerId)
              .length
        : 0;
    final paymentStatus = data['paymentStatus']?.toString() ?? 'pending';
    final shippingLabel = paymentStatus == 'paid'
        ? 'Paid · ready to fulfill'
        : 'Awaiting payment confirmation';
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.shopping_bag_outlined)),
        title: Text(
          'Order ${order.id}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${data['buyerName']?.toString().trim().isNotEmpty == true ? data['buyerName'] : 'Customer'} · '
          '$itemCount item(s) · $shippingLabel',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}
