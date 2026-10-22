// ignore_for_file: use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


class SellerListsubcategeryProductPage extends StatefulWidget {
  final String? sellerId;
  final MapEntry<String, int> category;
  const SellerListsubcategeryProductPage({super.key, required this.category, required this.sellerId});

  @override
  State<SellerListsubcategeryProductPage> createState() => _SellerListsubcategeryProductPageState();
}

class _SellerListsubcategeryProductPageState extends State<SellerListsubcategeryProductPage> {

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _productsStream;

  late final String? _sellerId;

  bool get isOwner => user != null && user!.uid == _sellerId;

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

    @override
  void initState() {

    _sellerId = widget.sellerId ?? user!.uid;


    _productsStream = _firestore
        .collection("products")
        .where('sellerId', isEqualTo: _sellerId)
        .where('subCategoryName', isEqualTo: widget.category.key)
        .snapshots();

    super.initState();
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        foregroundColor: theme.primary,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("${widget.category.key} (${widget.category.value})"),
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0.1),
                border: Border(
                  bottom: BorderSide(
                    color: theme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

      body: StreamBuilder(
        stream: _productsStream, 
        builder: (context, psnapshot){

          if (psnapshot.hasError) {
          return Center(
            child: Text('Error: ${psnapshot.error}'),
          );
        }

        if (psnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!psnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final products = psnapshot.data?.docs ?? [];

        if (products.isEmpty) {
          return const Center(
            child: Text('No products in this subcategory'),
          );
        }

          return  isOwner ? 
          _buildProduct(products)
          :_buildProduct(products)
          ;
        }
        ),
    );
  }

  Widget _buildProduct(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> products,
  ) {
    final approvedProducts = products
        .where((doc) => doc.data()['status'] == 'approved')
        .toList();

    if (approvedProducts.isEmpty) {
      return const Center(child: Text('No products found'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: approvedProducts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.65,
      ),
      itemBuilder: (context, index) {
        final doc = approvedProducts[index];
        final product = doc.data();

        final imageUrl = product['coverImage'] as String?;
        final name = product['name']?.toString() ?? 'Product';

        final minPrice = (product['minPrice'] as num?)?.toDouble();
        final maxPrice = (product['maxPrice'] as num?)?.toDouble();

        final totalStock = (product['totalStock'] as num?)?.toInt() ?? 0;

        final hasVariation =
            product['attributes'] is List &&
            (product['attributes'] as List).length > 1;

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          elevation: 1,
          color: Theme.of(context).colorScheme.onPrimary,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ProductDetailPage(product: Product.fromFirestore(doc)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl != null && imageUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          memCacheHeight: 550,
                          memCacheWidth: 550,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.broken_image_outlined),
                        )
                      else
                        const Icon(Icons.image_outlined, size: 45),

                      if (totalStock <= 0)
                        Container(
                          color: Colors.black54,
                          alignment: Alignment.center,
                          child: const Text(
                            'OUT OF STOCK',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Product information
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 6),

                      if (minPrice != null && maxPrice != null)
                        Text(
                          minPrice == maxPrice
                              ? 'RM ${minPrice.toStringAsFixed(2)}'
                              : 'RM ${minPrice.toStringAsFixed(2)}'
                                    ' - RM ${maxPrice.toStringAsFixed(2)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                      _buildRatingSummary(doc.id),

                      if (hasVariation)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Multiple variations',
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ),

                      const SizedBox(height: 4),

                      Text(
                        totalStock > 0 ? 'Stock: $totalStock' : 'Unavailable',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRatingSummary(String productId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('products')
          .doc(productId)
          .collection('reviews')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }
        if (!snapshot.hasData) {
          return const SizedBox(height: 16);
        }

        final ratings = snapshot.data!.docs
            .map((review) => review.data()['rating'])
            .whereType<num>()
            .toList();
        if (ratings.isEmpty) {
          return const Text(
            'No reviews yet',
            maxLines: 1,
            style: TextStyle(fontSize: 11, color: Colors.grey),
          );
        }

        final average =
            ratings.fold<double>(
              0,
              (total, rating) => total + rating.toDouble(),
            ) /
            ratings.length;

        return Row(
          children: [
            Icon(Icons.star, size: 14, color: Colors.amber.shade700),
            const SizedBox(width: 3),
            Text(
              '${average.toStringAsFixed(1)} (${ratings.length})',
              maxLines: 1,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        );
      },
    );
  }
}
