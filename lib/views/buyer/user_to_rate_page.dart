import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/services/database/seller_order_service.dart';
import 'package:apumart/views/buyer/user_my_reviews_page.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UToRatePage extends StatefulWidget {
  const UToRatePage({super.key});

  @override
  State<UToRatePage> createState() => _UToRatePageState();
}

class _UToRatePageState extends State<UToRatePage> {
  final Map<String, int> _ratings = {};

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFFFCF5),
        body: Center(child: Text('Sign in to rate items.')),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFCF5),
        appBar: AppBar(
          automaticallyImplyLeading: true,
          backgroundColor: const Color(0xFFFFFCF5),
          title: const Text('My Rating'),
          bottom: const TabBar(
            labelColor: Color.fromARGB(255, 42, 12, 177),
            unselectedLabelColor: Colors.black87,
            indicatorColor: Color.fromARGB(255, 4, 24, 84),
            tabs: [
              Tab(text: 'To Rate'),
              Tab(text: 'My Reviews'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PendingReviews(
              userId: user.uid,
              ratings: _ratings,
              onRating: _setRating,
            ),
            const UMyReviewsPage(showAppBar: false),
          ],
        ),
      ),
    );
  }

  void _setRating(String key, int rating) {
    setState(() => _ratings[key] = rating);
  }
}

class _PendingReviews extends StatelessWidget {
  const _PendingReviews({
    required this.userId,
    required this.ratings,
    required this.onRating,
  });

  final String userId;
  final Map<String, int> ratings;
  final void Function(String key, int rating) onRating;

  @override
  Widget build(BuildContext context) {
    final orders = FirebaseFirestore.instance
        .collection('orders')
        .where('buyerId', isEqualTo: userId)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: orders,
      builder: (context, orderSnapshot) {
        if (orderSnapshot.hasError) {
          return _message(
            'Could not load completed orders: ${orderSnapshot.error}',
          );
        }
        if (!orderSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return FutureBuilder<List<_RateItem>>(
          future: _loadPendingItems(userId, orderSnapshot.data!.docs),
          builder: (context, itemsSnapshot) {
            if (itemsSnapshot.hasError) {
              return _message(
                'Could not load items for rating: ${itemsSnapshot.error}',
              );
            }
            if (!itemsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final items = itemsSnapshot.data!;
            if (items.isEmpty) {
              final hasCollectedPurchase = orderSnapshot.data!.docs.any((
                order,
              ) {
                final data = order.data();
                final rawStatuses = data['sellerOrderStatuses'];
                return data['status']?.toString().toLowerCase() ==
                        'collected' ||
                    (rawStatuses is Map &&
                        rawStatuses.values.any(
                          (value) => value == 'completed',
                        ));
              });
              return _emptyState(hasCollectedPurchase: hasCollectedPurchase);
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.rate_review_outlined,
                        color: Color.fromRGBO(80, 63, 233, 1),
                        size: 27,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Share your experience with other shoppers',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final item in items)
                  _RateItemCard(
                    item: item,
                    rating: ratings[item.key] ?? 0,
                    onRating: onRating,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<List<_RateItem>> _loadPendingItems(
    String userId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) async {
    final itemsByKey = <String, _RateItem>{};
    final reviewReferences =
        <String, DocumentReference<Map<String, dynamic>>>{};

    for (final order in orders) {
      final data = order.data();
      final rawItems = data['items'];
      if (rawItems is! List) continue;

      for (final raw in rawItems.whereType<Map>()) {
        final sellerId = raw['sellerId']?.toString() ?? '';
        final sellerCompleted = sellerId.isNotEmpty
            ? SellerOrderService.orderStatusForSeller(data, sellerId) ==
                  'completed'
            : data['status']?.toString().toLowerCase() == 'collected';
        if (!sellerCompleted) continue;
        final productId = raw['productId']?.toString() ?? '';
        if (productId.isEmpty) continue;
        final reviewId = '${order.id}_${userId}_$productId';
        itemsByKey.putIfAbsent(
          reviewId,
          () => _RateItem(
            key: reviewId,
            orderId: order.id,
            productId: productId,
            title: raw['title']?.toString() ?? 'Product',
            imageUrl: raw['imageUrl']?.toString() ?? '',
            seller: raw['seller']?.toString() ?? 'Seller',
            sellerId: raw['sellerId']?.toString() ?? '',
            createdAt: data['createdAt'] is Timestamp
                ? data['createdAt'] as Timestamp
                : null,
          ),
        );
        reviewReferences[reviewId] = FirebaseFirestore.instance
            .collection('products')
            .doc(productId)
            .collection('reviews')
            .doc(reviewId);
      }
    }

    final reviewSnapshots = await Future.wait(
      reviewReferences.entries.map(
        (entry) async => (key: entry.key, snapshot: await entry.value.get()),
      ),
    );
    for (final review in reviewSnapshots) {
      final data = review.snapshot.data();
      if (review.snapshot.exists &&
          data != null &&
          (data['userId'] == null || data['userId'] == userId)) {
        itemsByKey.remove(review.key);
      }
    }

    final items = itemsByKey.values.toList();
    items.sort((a, b) {
      final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
      return bTime.compareTo(aTime);
    });
    return items;
  }

  Widget _emptyState({required bool hasCollectedPurchase}) {
    final title = hasCollectedPurchase
        ? "You're all caught up"
        : 'No completed purchases yet';
    final message = hasCollectedPurchase
        ? 'You have reviewed all your completed purchases. Your feedback helps other shoppers.'
        : 'Once you complete a purchase, you can rate the item and share your experience here.';
    final icon = hasCollectedPurchase
        ? Icons.task_alt_outlined
        : Icons.shopping_bag_outlined;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F3F8),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(icon, size: 38, color: const Color(0xFF073566)),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(String text) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Text(text)),
  );
}

class _RateItem {
  const _RateItem({
    required this.key,
    required this.orderId,
    required this.productId,
    required this.title,
    required this.imageUrl,
    required this.seller,
    required this.sellerId,
    required this.createdAt,
  });
  final String key, orderId, productId, title, imageUrl, seller, sellerId;
  final Timestamp? createdAt;
}

class _RateItemCard extends StatefulWidget {
  const _RateItemCard({
    required this.item,
    required this.rating,
    required this.onRating,
  });
  final _RateItem item;
  final int rating;
  final void Function(String, int) onRating;

  @override
  State<_RateItemCard> createState() => _RateItemCardState();
}

class _RateItemCardState extends State<_RateItemCard> {
  bool _openingReview = false;

  Future<void> _openReview() async {
    if (_openingReview) return;
    setState(() => _openingReview = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.item.productId)
          .get();
      if (!snapshot.exists) {
        throw StateError('This product is no longer available.');
      }
      final data = snapshot.data();
      if (data == null) throw StateError('Could not load product details.');
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailPage(
            product: Product.fromData(snapshot.id, data),
            reviewOrderId: widget.item.orderId,
            initialReviewRating: widget.rating == 0 ? 5 : widget.rating,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open review: $error')));
    } finally {
      if (mounted) setState(() => _openingReview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.seller,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: item.imageUrl.isEmpty
                      ? const ColoredBox(
                          color: Color(0xFFF2F2F2),
                          child: Icon(Icons.image_outlined),
                        )
                      : CachedNetworkImage(
                        memCacheWidth: 450,
                        memCacheHeight: 450,
                          imageUrl: item.imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => const ColoredBox(
                            color: Color(0xFFF2F2F2),
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _openingReview ? null : _openReview,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 7, 10, 85),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        child: Text(_openingReview ? 'Opening…' : 'Review'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Rate this item',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => widget.onRating(item.key, i),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 30),
                    icon: Icon(
                      Icons.star,
                      size: 25,
                      color: i <= widget.rating
                          ? const Color(0xFFFFB21A)
                          : const Color(0xFFE2E2E2),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
