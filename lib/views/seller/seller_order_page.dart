import 'package:apumart/services/database/seller_order_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SOrderPage extends StatelessWidget {
  const SOrderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final seller = FirebaseAuth.instance.currentUser;
    if (seller == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view seller orders.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Customer orders'),
      scrolledUnderElevation:0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('sellerIds', arrayContains: seller.uid)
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
              final aCreatedAt = a.data()['createdAt'];
              final bCreatedAt = b.data()['createdAt'];
              final aMillis = aCreatedAt is Timestamp
                  ? aCreatedAt.millisecondsSinceEpoch
                  : 0;
              final bMillis = bCreatedAt is Timestamp
                  ? bCreatedAt.millisecondsSinceEpoch
                  : 0;
              return bMillis.compareTo(aMillis);
            });
          if (orders.isEmpty) {
            return const Center(child: Text('No customer orders yet.'));
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 80),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _SellerOrderCard(order: orders[index], sellerId: seller.uid),
            ),
          );
        },
      ),
    );
  }
}

class _SellerOrderCard extends StatefulWidget {
  const _SellerOrderCard({required this.order, required this.sellerId});

  final QueryDocumentSnapshot<Map<String, dynamic>> order;
  final String sellerId;

  @override
  State<_SellerOrderCard> createState() => _SellerOrderCardState();
}

class _SellerOrderCardState extends State<_SellerOrderCard> {
  bool _updating = false;

  Future<void> _confirmPaymentReceived() async {
    setState(() => _updating = true);
    try {
      await SellerOrderService.confirmPaymentReceived(widget.order.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order confirmed. Items are ready to ship.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not confirm payment: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _markReadyToShip() async {
    setState(() => _updating = true);
    try {
      await SellerOrderService.markReadyToShip(widget.order.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update order: $error')));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _markShipped() async {
    setState(() => _updating = true);
    try {
      await SellerOrderService.markShipped(widget.order.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not mark order shipped: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _reviewReturnRefundRequest(String decision) async {
    final approved = decision == 'approved';
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approved ? 'Approve request?' : 'Reject request?'),
        content: Text(
          approved
              ? 'This records approval. Any refund must still be arranged manually.'
              : 'The buyer will see that this request was rejected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(approved ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (shouldContinue != true || !mounted) return;

    setState(() => _updating = true);
    try {
      await SellerOrderService.reviewReturnRefundRequest(
        orderId: widget.order.id,
        decision: decision,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approved ? 'Request approved.' : 'Request rejected.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update request: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _markRefundCompleted() async {
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm refund sent?'),
        content: const Text(
          'Only confirm after you have transferred the refund to the buyer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Refund sent'),
          ),
        ],
      ),
    );
    if (shouldContinue != true || !mounted) return;

    setState(() => _updating = true);
    try {
      await SellerOrderService.markRefundCompleted(widget.order.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Refund marked as completed.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not complete refund: $error')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.order.data();
    final rawItems = data['items'];
    final sellerItems = rawItems is List
        ? rawItems.whereType<Map>().where(
            (item) => item['sellerId'] == widget.sellerId,
          )
        : <Map>[];
    final items = sellerItems.toList();
    final isPaid =
        SellerOrderService.paymentStatusForSeller(data, widget.sellerId) ==
        'paid';
    final isCancelled = data['status'] == 'cancelled';
    final rawSellerRequests = data['sellerReturnRequests'];
    final rawSellerRequest = rawSellerRequests is Map
        ? rawSellerRequests[widget.sellerId]
        : null;
    final sellerRequest = rawSellerRequest is Map ? rawSellerRequest : null;
    final legacyRequestApplies =
        sellerRequest == null &&
        data['returnRequestStatus'] != null &&
        (data['sellerIds'] is! List ||
            (data['sellerIds'] as List).length == 1);
    final returnRequestStatus = sellerRequest?['status']?.toString() ??
        (legacyRequestApplies
            ? data['returnRequestStatus']?.toString() ?? ''
            : '');
    final returnRequestType = sellerRequest?['type']?.toString() ??
        (legacyRequestApplies
            ? data['returnRequestType']?.toString() ?? 'return'
            : 'return');
    final returnRequestReason = sellerRequest?['reason']?.toString() ??
        (legacyRequestApplies
            ? data['returnRequestReason']?.toString() ??
                  'No reason provided.'
            : 'No reason provided.');
    final allReady =
        items.isNotEmpty &&
        items.every((item) => item['shippingStatus'] == 'to_ship');
    final allShipped =
        items.isNotEmpty &&
        items.every((item) => item['shippingStatus'] == 'to_receive');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order ${widget.order.id}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Customer: ${data['buyerName']?.toString().trim().isNotEmpty == true ? data['buyerName'] : 'Customer'}',
            ),
            Text('Address: ${data['address']?.toString() ?? 'No address'}'),
            for (final item in items) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item['productName']?.toString() ?? item['title']?.toString() ?? 'Product'} · '
                            '${item['variant']?.toString() ?? 'Standard'} · '
                            'Qty ${item['quantity'] ?? 1}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Shipping status: '
                            '${_shippingStatusLabel(item['shippingStatus'])}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(_shippingStatusLabel(item['shippingStatus'])),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (returnRequestStatus.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F5FA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${returnRequestType == 'refund' ? 'Refund' : 'Return'} '
                      'request · ${returnRequestStatus.toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      returnRequestReason,
                    ),
                    if (returnRequestStatus == 'pending') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _updating
                                  ? null
                                  : () =>
                                        _reviewReturnRefundRequest('rejected'),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: _updating
                                  ? null
                                  : () =>
                                        _reviewReturnRefundRequest('approved'),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (returnRequestStatus == 'approved' &&
                        returnRequestType == 'refund')
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Arrange the approved refund manually with the buyer.',
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _updating
                                    ? null
                                    : _markRefundCompleted,
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Mark refund completed'),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (isCancelled)
              const Chip(label: Text('CANCELLED'))
            else if (!isPaid) ...[
              const Text(
                'Verify payment outside the app before confirming. '
                'Confirming marks your items ready to ship.',
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _updating ? null : _confirmPaymentReceived,
                  icon: _updating
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_outlined),
                  label: Text(
                    _updating ? 'Confirming…' : 'Confirm order & ready to ship',
                  ),
                ),
              ),
            ] else if (allShipped)
              const Chip(label: Text('SHIPPED'))
            else if (allReady)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Chip(label: Text('READY TO SHIP')),
                  FilledButton.icon(
                    onPressed: _updating ? null : _markShipped,
                    icon: _updating
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.local_shipping_outlined),
                    label: Text(_updating ? 'Updating…' : 'Mark as shipped'),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'After you finish packing, tap below to mark this '
                      'order ready to ship out.',
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _updating ? null : _markReadyToShip,
                      icon: _updating
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.local_shipping_outlined),
                      label: Text(
                        _updating ? 'Updating…' : 'Ready to ship out',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _shippingStatusLabel(dynamic status) {
    return switch (status?.toString()) {
      'processing' => 'Processing',
      'to_ship' => 'Ready to ship',
      'to_receive' => 'Shipped',
      _ => 'Pending',
    };
  }
}
