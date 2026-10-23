import 'package:apumart/services/database/cart_service.dart';
import 'package:apumart/services/database/buyer_order_service.dart';
import 'package:apumart/services/database/review_service.dart';
import 'package:apumart/services/database/seller_order_service.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:apumart/views/buyer/user_cart_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

enum BuyerOrderFilter { all, toPay, toShip, toReceive, completed, cancelled }

String? _legacyShippingStatus(String? status) {
  return switch (status?.trim().toLowerCase().replaceAll('_', ' ')) {
    'ready for ship' || 'ready to ship' || 'to ship' => 'to_ship',
    'shipped' || 'to receive' => 'to_receive',
    _ => null,
  };
}

class UOrderPage extends StatefulWidget {
  const UOrderPage({super.key, this.filter = BuyerOrderFilter.all});

  final BuyerOrderFilter filter;

  @override
  State<UOrderPage> createState() => _UOrderPageState();
}

class _UOrderPageState extends State<UOrderPage> {
  bool _receiveReminderShown = false;

  @override
  void initState() {
    super.initState();
    if (widget.filter == BuyerOrderFilter.toReceive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showReceiveReminder();
      });
    }
  }

  Future<void> _showReceiveReminder() async {
    if (_receiveReminderShown) return;
    _receiveReminderShown = true;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .where('buyerId', isEqualTo: user.uid)
          .get();
      final hasParcelAwaitingReceipt = snapshot.docs.any((order) {
        final data = order.data();
        if (data['status'] == 'cancelled' || data['status'] == 'collected') {
          return false;
        }
        final rawItems = data['items'];
        return rawItems is List &&
            rawItems.whereType<Map>().any(
              (item) => item['shippingStatus'] == 'to_receive',
            );
      });
      if (!mounted || !hasParcelAwaitingReceipt) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.mark_email_unread_outlined,
            color: Color(0xFF073566),
            size: 36,
          ),
          title: const Text('Parcel delivered?'),
          content: const Text(
            'When your parcel has arrived, tap “Confirm received” on the order '
            'to confirm it and move it to Completed. If it has not arrived, '
            'you can leave it here for now.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Got it'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not check parcel status: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view your orders.')),
      );
    }

    return DefaultTabController(
      length: BuyerOrderFilter.values.length,
      initialIndex: widget.filter.index,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Purchases'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            onTap: (index) {
              if (index == BuyerOrderFilter.toReceive.index) {
                _showReceiveReminder();
              }
            },
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'To Pay'),
              Tab(text: 'To Ship'),
              Tab(text: 'To Receive'),
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('orders')
              .where('buyerId', isEqualTo: user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load orders: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final orders = snapshot.data!.docs.toList()
              ..sort((a, b) {
                final aDate = a.data()['createdAt'];
                final bDate = b.data()['createdAt'];
                final aTime = aDate is Timestamp
                    ? aDate.millisecondsSinceEpoch
                    : 0;
                final bTime = bDate is Timestamp
                    ? bDate.millisecondsSinceEpoch
                    : 0;
                return bTime.compareTo(aTime);
              });

            return TabBarView(
              children: [
                for (final tab in BuyerOrderFilter.values)
                  _buildOrdersForTab(orders, tab),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrdersForTab(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
    BuyerOrderFilter tab,
  ) {
    final matchingOrders = orders
        .where((order) => _matchesFilter(order.data(), tab))
        .toList();
    if (matchingOrders.isEmpty) {
      return const Center(child: Text('There are no orders in this section.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: matchingOrders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _OrderCard(order: matchingOrders[index]),
    );
  }

  bool _matchesFilter(Map<String, dynamic> data, BuyerOrderFilter tab) {
    final status = data['status']?.toString().toLowerCase();
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map>().toList()
        : <Map>[];
    final sellerIds = <String>{
      if (data['sellerIds'] is List)
        ...(data['sellerIds'] as List).whereType<String>(),
      ...items
          .map((item) => item['sellerId']?.toString() ?? '')
          .where((sellerId) => sellerId.isNotEmpty),
    };
    final sellerStatuses = sellerIds
        .map(
          (sellerId) => SellerOrderService.orderStatusForSeller(data, sellerId),
        )
        .toList();

    return switch (tab) {
      BuyerOrderFilter.all => true,
      BuyerOrderFilter.toPay =>
        status != 'cancelled' && sellerStatuses.contains('to_pay'),
      BuyerOrderFilter.toShip =>
        status != 'cancelled' && sellerStatuses.contains('to_ship'),
      BuyerOrderFilter.toReceive =>
        status != 'cancelled' && sellerStatuses.contains('to_receive'),
      BuyerOrderFilter.completed =>
        status == 'collected' || sellerStatuses.contains('completed'),
      BuyerOrderFilter.cancelled => status == 'cancelled',
    };
  }
}

class _OrderCard extends StatefulWidget {
  const _OrderCard({required this.order});

  final QueryDocumentSnapshot<Map<String, dynamic>> order;

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _updating = false;

  Future<void> _cancelOrder() async {
    setState(() => _updating = true);
    try {
      await BuyerOrderService.cancelOrder(widget.order.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Order cancelled.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not cancel order: $error')));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _markCollected(String sellerId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm parcel received'),
        content: const Text(
          'Confirm only if your parcel has arrived. This will move the order '
          'to Completed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm received'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _updating = true);
    try {
      await ReviewService.markOrderCollected(widget.order.id, sellerId);
      if (!mounted) return;
      DefaultTabController.of(context)
          .animateTo(BuyerOrderFilter.completed.index);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order moved to Completed.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not confirm order collection: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _requestReturnRefund(String sellerId) async {
    final request = await showDialog<({String type, String reason})>(
      context: context,
      builder: (_) => const _ReturnRefundDialog(),
    );
    if (request == null || !mounted) return;

    setState(() => _updating = true);
    try {
      await BuyerOrderService.requestReturnRefund(
        orderId: widget.order.id,
        sellerId: sellerId,
        requestType: request.type,
        reason: request.reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Return/refund request sent to seller.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit request: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.order.data();
    final status = data['status']?.toString() ?? 'pending';
    final legacyShippingStatus = _legacyShippingStatus(status);
    final items = data['items'];
    final orderItems = items is List
        ? items.whereType<Map>().toList()
        : <Map>[];
    final paymentStatus =
        data['paymentStatus']?.toString().toLowerCase() ?? 'pending';
    final returnRequestStatus = data['returnRequestStatus']?.toString() ?? '';
    final returnRequestType = data['returnRequestType']?.toString() ?? 'return';
    final rawSellerReturnRequests = data['sellerReturnRequests'];
    final totalQuantity = orderItems.fold<int>(0, (runningTotal, item) {
      final quantity = item['quantity'];
      return runningTotal + (quantity is num ? quantity.toInt() : 1);
    });
    final subtotal = data['subtotal'];
    final subtotalValue = subtotal is num
        ? subtotal.toDouble()
        : orderItems.fold<double>(0, (runningTotal, item) {
            final price = item['price'];
            final quantity = item['quantity'];
            return runningTotal +
                (price is num ? price.toDouble() : 0) *
                    (quantity is num ? quantity.toInt() : 1);
          });
    final shippingFee = data['shippingFee'];
    final shippingFeeValue = shippingFee is num ? shippingFee.toDouble() : 0.0;
    final total = data['total'];
    final totalValue = total is num
        ? total.toDouble()
        : subtotalValue + shippingFeeValue;
    final itemsBySeller = <String, List<Map>>{};
    for (final item in orderItems) {
      final sellerId = item['sellerId']?.toString() ?? '';
      final sellerName = item['seller']?.toString().trim() ?? '';
      final sellerKey = sellerId.isNotEmpty
          ? sellerId
          : sellerName.isNotEmpty
          ? sellerName
          : 'campus-seller';
      itemsBySeller.putIfAbsent(sellerKey, () => []).add(item);
    }
    final hasConfirmedSeller = itemsBySeller.keys.any((sellerId) {
      return SellerOrderService.paymentStatusForSeller(data, sellerId) ==
          'paid';
    });
    final shopStatuses = itemsBySeller.keys
        .map(
          (sellerId) => SellerOrderService.orderStatusForSeller(data, sellerId),
        )
        .toList();
    final allItemsShipped =
        shopStatuses.isNotEmpty &&
        shopStatuses.every(
          (shopStatus) =>
              shopStatus == 'to_receive' || shopStatus == 'completed',
        );
    final parcelReadyToShip = shopStatuses.contains('to_ship');
    final isCancelled = status == 'cancelled';
    final isDelivered = status == 'collected';
    final allShopsCompleted =
        shopStatuses.isNotEmpty &&
        shopStatuses.every((shopStatus) => shopStatus == 'completed');
    final hasRefundCompleted = rawSellerReturnRequests is Map
        ? rawSellerReturnRequests.values.whereType<Map>().any(
            (request) =>
                request['type'] == 'refund' && request['status'] == 'refunded',
          )
        : returnRequestType == 'refund' && returnRequestStatus == 'refunded';
    final showDeliveryBanner = allShopsCompleted || allItemsShipped;
    final distinctShopStatuses = shopStatuses.toSet();
    final overallStatusLabel = isCancelled
        ? 'CANCELLED'
        : allShopsCompleted
        ? hasRefundCompleted
              ? 'REFUND'
              : 'COMPLETED'
        : itemsBySeller.length == 1 && hasRefundCompleted
        ? 'REFUND'
        : distinctShopStatuses.length > 1
        ? 'MULTIPLE SHOP STATUS'
        : shopStatuses.isEmpty
        ? status.toUpperCase()
        : switch (shopStatuses.first) {
            'to_pay' => 'TO PAY',
            'to_ship' => 'TO SHIP',
            'to_receive' => 'TO RECEIVE',
            'completed' => 'COMPLETED',
            _ => status.toUpperCase(),
          };
    final deliveryDate = isDelivered
        ? _asDate(data['collectedAt']) ?? _latestShippedAt(orderItems)
        : _latestShippedAt(orderItems);

    return Card(
      color: Colors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 18),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Order summary · $totalQuantity item'
                    '${totalQuantity == 1 ? '' : 's'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  overallStatusLabel,
                  style: TextStyle(
                    color: isDelivered || allItemsShipped
                        ? const Color(0xFFD95B46)
                        : Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final entry in itemsBySeller.entries) ...[
              Builder(
                builder: (context) {
                  final shopItems = entry.value;
                  final firstItem = shopItems.first;
                  final shopName =
                      firstItem['seller']?.toString().trim().isNotEmpty == true
                      ? firstItem['seller'].toString().trim()
                      : 'Campus seller';
                  final shopPaymentStatus =
                      SellerOrderService.paymentStatusForSeller(
                        data,
                        firstItem['sellerId']?.toString() ?? entry.key,
                      );
                  final shopOrderStatus =
                      SellerOrderService.orderStatusForSeller(data, entry.key);
                  final rawShopRequest = rawSellerReturnRequests is Map
                      ? rawSellerReturnRequests[entry.key]
                      : null;
                  final shopRequest = rawShopRequest is Map
                      ? rawShopRequest
                      : null;
                  final legacyRequestApplies =
                      shopRequest == null &&
                      returnRequestStatus.isNotEmpty &&
                      (itemsBySeller.length == 1 ||
                          (data['sellerIds'] is List &&
                              (data['sellerIds'] as List).length == 1));
                  final shopRequestType =
                      shopRequest?['type']?.toString() ??
                      (legacyRequestApplies ? returnRequestType : '');
                  final shopRequestStatus =
                      shopRequest?['status']?.toString() ??
                      (legacyRequestApplies ? returnRequestStatus : '');
                  final shopQuantity = shopItems.fold<int>(0, (
                    runningTotal,
                    item,
                  ) {
                    final quantity = item['quantity'];
                    return runningTotal +
                        (quantity is num ? quantity.toInt() : 1);
                  });
                  final shopSubtotal = shopItems.fold<double>(0, (
                    runningTotal,
                    item,
                  ) {
                    final price = item['price'];
                    final quantity = item['quantity'];
                    return runningTotal +
                        (price is num ? price.toDouble() : 0) *
                            (quantity is num ? quantity.toInt() : 1);
                  });
                  final shopAllShipped =
                      shopItems.isNotEmpty &&
                      shopItems.every(
                        (item) =>
                            item['shippingStatus'] == 'to_receive' ||
                            legacyShippingStatus == 'to_receive',
                      );
                  final shopHasReadyItem = shopItems.any(
                    (item) =>
                        item['shippingStatus'] == 'to_ship' ||
                        legacyShippingStatus == 'to_ship',
                  );
                  final shopStatusLabel = switch (shopOrderStatus) {
                    'to_pay' => 'TO PAY · WAITING FOR SELLER',
                    'to_ship' => 'TO SHIP',
                    'to_receive' => 'TO RECEIVE',
                    'completed' => 'COMPLETED',
                    'cancelled' => 'CANCELLED',
                    _ =>
                      shopPaymentStatus != 'paid'
                          ? 'TO PAY · WAITING FOR SELLER'
                          : shopAllShipped
                          ? 'TO RECEIVE'
                          : shopHasReadyItem
                          ? 'TO SHIP'
                          : 'PAYMENT CONFIRMED',
                  };
                  final shopRefundCompleted =
                      shopRequestType == 'refund' &&
                      shopRequestStatus == 'refunded';
                  final displayedShopStatus = shopRefundCompleted
                      ? 'REFUND'
                      : shopStatusLabel;
                  final shopCanRequestReturn =
                      !isCancelled &&
                      !shopRefundCompleted &&
                      (shopOrderStatus == 'to_receive' ||
                          shopOrderStatus == 'completed');
                  final shopHasActiveRefund =
                      shopRequestType == 'refund' &&
                      (shopRequestStatus == 'pending' ||
                          shopRequestStatus == 'approved');

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.storefront_outlined, size: 18),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                shopName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                displayedShopStatus,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color:
                                      shopOrderStatus == 'completed' ||
                                          shopOrderStatus == 'to_receive'
                                      ? const Color(0xFF258F82)
                                      : Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        for (final item in shopItems)
                          _OrderProductRow(
                            item: item,
                            orderId: widget.order.id,
                            isCollected: shopOrderStatus == 'completed',
                            isCancelled: isCancelled,
                            showShippingStatus: shopPaymentStatus == 'paid',
                            fallbackShippingStatus: legacyShippingStatus,
                          ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '$shopQuantity item'
                            '${shopQuantity == 1 ? '' : 's'} · '
                            'RM ${shopSubtotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (shopRequestStatus.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: shopRequestStatus == 'rejected'
                                  ? const Color(0xFFFFF0EF)
                                  : const Color(0xFFF0F5FA),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${shopRequestType == 'refund' ? 'Refund' : 'Return'} '
                              'request: ${shopRequestStatus.toUpperCase()}'
                              '${shopRequestStatus == 'approved' && shopRequestType == 'refund' ? '. Contact the seller to arrange the refund.' : ''}'
                              '${shopRequest?['reason'] == null ? '' : '\nReason: ${shopRequest!['reason']}'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        if (shopCanRequestReturn) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton(
                              onPressed:
                                  _updating ||
                                      shopRequestStatus == 'pending' ||
                                      shopRequestStatus == 'approved'
                                  ? null
                                  : () => _requestReturnRefund(entry.key),
                              child: Text(
                                shopRequestStatus == 'pending'
                                    ? 'Request pending'
                                    : shopRequestStatus == 'approved'
                                    ? 'Request approved'
                                    : shopRequestStatus == 'rejected'
                                    ? 'Request again'
                                    : 'Return/Refund from $shopName',
                              ),
                            ),
                          ),
                        ],
                        if (shopOrderStatus == 'to_receive' &&
                            !shopHasActiveRefund &&
                            !isCancelled) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton(
                              onPressed: _updating
                                  ? null
                                  : () => _markCollected(entry.key),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFE45F49),
                                side: const BorderSide(
                                  color: Color(0xFFE45F49),
                                ),
                              ),
                              child: Text(
                                _updating ? 'Updating…' : 'Confirm received',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Subtotal ($totalQuantity item'
                    '${totalQuantity == 1 ? '' : 's'}): '
                    'RM ${subtotalValue.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (shippingFeeValue > 0)
                    Text(
                      'Shipping: RM ${shippingFeeValue.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 14),
                    ),
                  Text(
                    'Total: RM ${totalValue.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (showDeliveryBanner) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF9F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${isDelivered ? 'Delivered' : 'Shipped'}'
                        '${deliveryDate == null ? '' : ' on ${_formatDate(deliveryDate)}'}',
                        style: const TextStyle(
                          color: Color(0xFF258F82),
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Color(0xFF79BDB4)),
                  ],
                ),
              ),
            ] else if (parcelReadyToShip && !isCancelled && !isDelivered) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      color: Color(0xFF9A6500),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your parcel is ready for shipping. The seller is '
                        'preparing it for dispatch.',
                        style: TextStyle(
                          color: Color(0xFF765000),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (isCancelled) ...[
              const SizedBox(height: 12),
              const Text('This order has been cancelled.'),
            ],
            if (!isCancelled &&
                !isDelivered &&
                !hasConfirmedSeller &&
                (paymentStatus == 'pending' ||
                    paymentStatus == 'awaiting_seller_confirmation')) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 40,
                      child: OutlinedButton(
                        onPressed: _updating ? null : _cancelOrder,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          minimumSize: const Size.fromHeight(40),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          side: const BorderSide(color: Color(0xFFB0B0B0)),
                          shape: const StadiumBorder(),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(
                          _updating ? 'Updating…' : 'Cancel order',
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (!isCancelled &&
                !isDelivered &&
                hasConfirmedSeller &&
                paymentStatus != 'paid') ...[
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerRight,
                child: Chip(
                  avatar: Icon(Icons.hourglass_top, size: 18),
                  label: Text('Waiting for other shops'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  DateTime? _asDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  DateTime? _latestShippedAt(List<Map> items) {
    final dates = items
        .map((item) => _asDate(item['shippedAt']))
        .whereType<DateTime>()
        .toList();
    if (dates.isEmpty) return null;
    return dates.reduce((latest, date) => date.isAfter(latest) ? date : latest);
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${localDate.day} ${months[localDate.month - 1]}';
  }
}

class _OrderProductRow extends StatefulWidget {
  const _OrderProductRow({
    required this.item,
    required this.orderId,
    required this.isCollected,
    required this.isCancelled,
    required this.showShippingStatus,
    required this.fallbackShippingStatus,
  });

  final Map item;
  final String orderId;
  final bool isCollected;
  final bool isCancelled;
  final bool showShippingStatus;
  final String? fallbackShippingStatus;

  @override
  State<_OrderProductRow> createState() => _OrderProductRowState();
}

class _OrderProductRowState extends State<_OrderProductRow> {
  final _reviewController = TextEditingController();
  bool _showReviewForm = false;
  bool _isSubmittingReview = false;
  bool _reviewSubmitted = false;
  int _rating = 5;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_isSubmittingReview) return;
    setState(() => _isSubmittingReview = true);
    try {
      await ReviewService.submitReview(
        orderId: widget.orderId,
        productId: widget.item['productId']?.toString() ?? '',
        productTitle: widget.item['title']?.toString() ?? 'Product',
        rating: _rating,
        comment: _reviewController.text,
      );
      if (!mounted) return;
      setState(() {
        _reviewSubmitted = true;
        _showReviewForm = false;
        _reviewController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks! Your review was submitted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingReview = false);
    }
  }

  Future<void> _buyAgain(BuildContext context) async {
    final item = widget.item;
    final productId = item['productId']?.toString() ?? '';
    if (productId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product details are unavailable.')),
      );
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .get();
      if (!snapshot.exists) {
        throw StateError('This product is no longer available.');
      }
      final data = snapshot.data();
      if (data == null) throw StateError('Could not load product details.');

      final product = Product.fromData(snapshot.id, data);
      if (!product.isApproved || !product.isAvailable) {
        throw StateError('This product is not currently available.');
      }

      final savedVariant = item['variant']?.toString() ?? 'Standard';
      final savedVariantIndexValue = item['variantIndex'];
      var variantIndex = savedVariantIndexValue is num
          ? savedVariantIndexValue.toInt()
          : 0;
      late final ProductVariant variant;
      if (product.variants.isEmpty) {
        variant = ProductVariant(
          label: savedVariant,
          price: product.price,
          stock: product.totalStock,
        );
      } else {
        if (variantIndex < 0 ||
            variantIndex >= product.variants.length ||
            product.variants[variantIndex].label != savedVariant) {
          variantIndex = product.variants.indexWhere(
            (candidate) => candidate.label == savedVariant,
          );
        }
        if (variantIndex < 0) {
          throw StateError('The original option is no longer available.');
        }
        variant = product.variants[variantIndex];
      }

      final rawQuantity = item['quantity'];
      final quantityToAdd = rawQuantity is num ? rawQuantity.toInt() : 1;
      await CartService.addItem(
        productId: product.id,
        title: product.title,
        imageUrl: product.imageUrl,
        seller: product.seller,
        sellerId: product.sellerId,
        variant: variant.label,
        variantIndex: variantIndex,
        price: variant.price,
        stock: variant.stock,
        quantityToAdd: quantityToAdd,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.surface,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Expanded(
                child: Text(
                  '${product.title} added to your cart.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const UCartPage()),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
                child: const Text('View cart'),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not buy again: $error')));
    }
  }

  Future<void> _openProductDetails(BuildContext context) async {
    final item = widget.item;
    final productId = item['productId']?.toString() ?? '';
    if (productId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product details are unavailable.')),
      );
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .get();
      if (!snapshot.exists) {
        throw StateError('This product is no longer available.');
      }
      final data = snapshot.data();
      if (data == null) throw StateError('Could not load product details.');
      final product = Product.fromData(snapshot.id, data);
      final savedVariant = item['variant']?.toString() ?? 'Standard';
      final variantIndexValue = item['variantIndex'];
      var variantIndex = variantIndexValue is num
          ? variantIndexValue.toInt()
          : 0;
      if (product.variants.isNotEmpty &&
          (variantIndex < 0 ||
              variantIndex >= product.variants.length ||
              product.variants[variantIndex].label != savedVariant)) {
        final matchingIndex = product.variants.indexWhere(
          (variant) => variant.label == savedVariant,
        );
        variantIndex = matchingIndex >= 0 ? matchingIndex : 0;
      }

      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailPage(
            product: product,
            initialVariantIndex: variantIndex,
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open product: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isCollected = widget.isCollected;
    final isCancelled = widget.isCancelled;
    final shippingStatus =
        item['shippingStatus']?.toString() ?? widget.fallbackShippingStatus;
    final productId = item['productId']?.toString() ?? '';
    final title =
        item['productName']?.toString() ??
        item['title']?.toString() ??
        'Product';
    final imageUrl = item['imageUrl']?.toString() ?? '';
    final variant = item['variant']?.toString() ?? 'Standard';
    final rawPrice = item['price'];
    final price = rawPrice is num ? rawPrice.toDouble() : 0.0;
    final rawQuantity = item['quantity'];
    final quantity = rawQuantity is num ? rawQuantity.toInt() : 1;
    final product = Product(
      id: productId,
      title: title,
      categoryId: '',
      categoryName: '',
      seller: item['seller']?.toString() ?? 'Campus seller',
      price: price,
      imageUrl: imageUrl,
      isAvailable: false,
      isApproved: true,
      createdAt: null,
      emoji: '🛍️',
      bg: const Color(0xFFEAF1E8),
      sellerId: item['sellerId']?.toString() ?? '',
      totalStock: 0,
    );

    final actionButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.primary,
      minimumSize: const Size(112, 40),
      fixedSize: const Size(112, 40),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      side: const BorderSide(color: Color(0xFFB0B0B0)),
      shape: const StadiumBorder(),
      visualDensity: VisualDensity.compact,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 96,
                height: 96,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: product.bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: imageUrl.isEmpty
                    ? Center(child: Text(product.emoji))
                    : CachedNetworkImage(
                      memCacheHeight: 400,
                       memCacheWidth: 400,
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            Center(child: Text(product.emoji)),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _openProductDetails(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$variant · RM ${price.toStringAsFixed(2)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '×$quantity',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      if (widget.showShippingStatus &&
                          shippingStatus == 'to_ship')
                        const Text(
                          'Ready for shipping',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else if (widget.showShippingStatus &&
                          shippingStatus == 'to_receive')
                        const Text(
                          'Shipped',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if ((isCollected || isCancelled) && productId.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (isCollected)
                    SizedBox(
                      width: 112,
                      height: 40,
                      child: OutlinedButton(
                        onPressed: _reviewSubmitted
                            ? null
                            : () => setState(
                                () => _showReviewForm = !_showReviewForm,
                              ),
                        style: actionButtonStyle,
                        child: Text(
                          _reviewSubmitted
                              ? 'Reviewed'
                              : _showReviewForm
                              ? 'Close'
                              : 'Rate',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 112,
                    height: 40,
                    child: OutlinedButton.icon(
                      onPressed: () => _buyAgain(context),
                      style: actionButtonStyle,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text(
                        'Buy again',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isCollected && _showReviewForm && !_reviewSubmitted) ...[
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Write a review',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Row(
                  children: List.generate(
                    5,
                    (index) => IconButton(
                      onPressed: _isSubmittingReview
                          ? null
                          : () => setState(() => _rating = index + 1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      icon: Icon(
                        index < _rating ? Icons.star : Icons.star_border,
                        color: Colors.amber.shade700,
                      ),
                    ),
                  ),
                ),
                TextField(
                  controller: _reviewController,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Share your experience with this item',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _isSubmittingReview ? null : _submitReview,
                    child: Text(
                      _isSubmittingReview ? 'Submitting…' : 'Submit review',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReturnRefundDialog extends StatefulWidget {
  const _ReturnRefundDialog();

  @override
  State<_ReturnRefundDialog> createState() => _ReturnRefundDialogState();
}

class _ReturnRefundDialogState extends State<_ReturnRefundDialog> {
  final _reasonController = TextEditingController();
  String _requestType = 'refund';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request return / refund'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _requestType,
            decoration: const InputDecoration(labelText: 'Request type'),
            items: const [
              DropdownMenuItem(value: 'refund', child: Text('Refund')),
              DropdownMenuItem(value: 'return', child: Text('Return')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _requestType = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Describe the issue (at least 10 characters)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'The seller will review your request. Any approved refund '
            'must be arranged manually.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final reason = _reasonController.text.trim();
            if (reason.length < 10) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please provide at least 10 characters.'),
                ),
              );
              return;
            }
            Navigator.pop(context, (type: _requestType, reason: reason));
          },
          child: const Text('Submit request'),
        ),
      ],
    );
  }
}
