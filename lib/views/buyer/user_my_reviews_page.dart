import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';

class UMyReviewsPage extends StatelessWidget {
  const UMyReviewsPage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFFFCF5),
        body: Center(child: Text('Sign in to view your reviews.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFCF5),
      appBar: showAppBar ? AppBar(title: const Text('My Reviews')) : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('buyerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, ordersSnapshot) {
          if (ordersSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load your orders: ${ordersSnapshot.error}',
                ),
              ),
            );
          }
          if (!ordersSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _loadReviews(user.uid, ordersSnapshot.data!.docs),
            builder: (context, reviewsSnapshot) {
              if (reviewsSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your reviews: ${reviewsSnapshot.error}',
                    ),
                  ),
                );
              }
              if (!reviewsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final reviews = reviewsSnapshot.data!;
              if (reviews.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('You have not written any reviews yet.'),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: reviews.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final data = reviews[index];
                  final productTitle =
                      data['productTitle']?.toString() ?? 'Product';
                  final comment = data['comment']?.toString() ?? '';
                  final ratingValue = data['rating'];
                  final rating = ratingValue is num
                      ? ratingValue.toInt().clamp(0, 5)
                      : 0;
                  final createdAt = data['createdAt'];
                  final date = createdAt is Timestamp
                      ? _formatDate(createdAt.toDate())
                      : null;
                  final productId = data['productId']?.toString() ?? '';

                  return Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: productId.isEmpty
                          ? null
                          : () => _openProduct(context, productId),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ReviewedProduct(
                              productId: productId,
                              fallbackTitle: productTitle,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                ...List.generate(
                                  5,
                                  (index) => Icon(
                                    index < rating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber.shade700,
                                    size: 18,
                                  ),
                                ),
                                if (date != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    date,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(comment),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openProduct(BuildContext context, String productId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .get();
      if (!context.mounted) return;
      final productData = snapshot.data();
      if (!snapshot.exists || productData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This product is no longer available.')),
        );
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailPage(
            product: Product.fromData(snapshot.id, productData),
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

  Future<List<Map<String, dynamic>>> _loadReviews(
    String userId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) async {
    final firestore = FirebaseFirestore.instance;
    final reviewReferences =
        <
          String,
          ({
            String productId,
            DocumentReference<Map<String, dynamic>> reference,
          })
        >{};
    for (final order in orders) {
      final orderData = order.data();
      if (orderData['status']?.toString().toLowerCase() != 'collected') {
        continue;
      }
      final rawItems = orderData['items'];
      if (rawItems is! List) continue;

      for (final rawItem in rawItems.whereType<Map>()) {
        final productId = rawItem['productId']?.toString() ?? '';
        if (productId.isEmpty) continue;
        final reviewId = '${order.id}_${userId}_$productId';
        reviewReferences[reviewId] = (
          productId: productId,
          reference: firestore
              .collection('products')
              .doc(productId)
              .collection('reviews')
              .doc(reviewId),
        );
      }
    }

    final snapshots = await Future.wait(
      reviewReferences.entries.map(
        (entry) async => (
          reviewId: entry.key,
          productId: entry.value.productId,
          snapshot: await entry.value.reference.get(),
        ),
      ),
    );
    final reviews = <Map<String, dynamic>>[];
    for (final result in snapshots) {
      final data = result.snapshot.data();
      if (!result.snapshot.exists ||
          data == null ||
          (data['userId'] != null && data['userId'] != userId)) {
        continue;
      }
      reviews.add({
        ...data,
        'productId': data['productId']?.toString() ?? result.productId,
      });
    }
    reviews.sort((a, b) {
      final aCreatedAt = a['createdAt'];
      final bCreatedAt = b['createdAt'];
      final aTime = aCreatedAt is Timestamp
          ? aCreatedAt.millisecondsSinceEpoch
          : 0;
      final bTime = bCreatedAt is Timestamp
          ? bCreatedAt.millisecondsSinceEpoch
          : 0;
      return bTime.compareTo(aTime);
    });
    return reviews;
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    return '${localDate.day}/${localDate.month}/${localDate.year}';
  }
}

class _ReviewedProduct extends StatelessWidget {
  const _ReviewedProduct({
    required this.productId,
    required this.fallbackTitle,
  });

  final String productId;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    if (productId.isEmpty) return _productRow(context, fallbackTitle, '');

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Could not load product: ${snapshot.error}');
        }
        final productData = snapshot.data?.data();
        if (productData == null) return _productRow(context, fallbackTitle, '');

        final title =
            productData['name']?.toString() ??
            productData['brand']?.toString() ??
            fallbackTitle;
        final imageUrl = productData['coverImage']?.toString() ?? '';
        return _productRow(context, title, imageUrl);
      },
    );
  }

  Widget _productRow(BuildContext context, String title, String imageUrl) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 56,
            height: 56,
            child: imageUrl.isEmpty
                ? const ColoredBox(
                    color: Color(0xFFEAF1E8),
                    child: Icon(Icons.image_outlined),
                  )
                : CachedNetworkImage(
                  memCacheHeight: 450,
                  memCacheWidth: 450,
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => const ColoredBox(
                      color: Color(0xFFEAF1E8),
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
                'Reviewed product',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
