// ignore_for_file: use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/seller/seller_edit_product_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerSearchProductPage extends StatefulWidget {

  final String? sellerId;
  const SellerSearchProductPage({super.key, required this.sellerId});

  @override
  State<SellerSearchProductPage> createState() =>
      _SellerSearchProductPageState();
}

class _SellerSearchProductPageState extends State<SellerSearchProductPage> {
  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  final User? user = FirebaseAuth.instance.currentUser;

  final _firestore = FirebaseFirestore.instance;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _searchProduct;

  String _searchText = '';

  bool _isSearching = false;

  late final String? _sellerId;

  bool get isOwner => user != null && user!.uid == _sellerId;

  Future<void> _deleteProduct(
    QueryDocumentSnapshot<Map<String, dynamic>> productdata,
  ) async {
    try {
      await _firestore.collection("products").doc(productdata.id).delete();

      if (!context.mounted) return;
      Navigator.pop(context);
      Toast.showSuccess(
        'Product deleted successfully',
        context,
        Icon(Icons.done),
      );
    } catch (e) {
      if (!context.mounted) return;
      Toast.showError('Failed to delete product', context, Icon(Icons.error));
    }
  }

  Future<void> _confirmPage(
    QueryDocumentSnapshot<Map<String, dynamic>> productdata,
  ) async {
    await showCupertinoDialog(
      context: context,
      builder: (context) {
        return AlertDialog.adaptive(
          title: const Text("Confirm Delete?"),
          content: const Text(
            "Are you sure want to delete this product?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                _deleteProduct(productdata);
              },
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );
  }

  void _cancelSearch() {
    _searchController.clear();

    _searchFocusNode.unfocus();

    setState(() {
      _isSearching = false;
      _searchText = '';
    });
  }

  @override
  void initState() {
    super.initState();

    _sellerId = widget.sellerId ?? user!.uid;

    _searchProduct = _firestore
        .collection("products")
        .where('sellerId', isEqualTo: _sellerId)
        .snapshots();

    _searchFocusNode.addListener(() {
      setState(() {
        _isSearching = _searchFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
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
        title: Row(
          children: [
            Expanded(
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: "Product name",
                focusNode: _searchFocusNode,
                autofocus: true,
                onChanged: (value) {
                  setState(() {
                    _searchText = value.trim().toLowerCase();
                  });
                },
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) {
                return SizeTransition(
                  sizeFactor: animation,
                  axis: Axis.horizontal,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: _isSearching
                  ? Padding(
                      key: const ValueKey("cancel"),
                      padding: const EdgeInsets.only(left: 8),
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: _cancelSearch,
                        child: const Text("Cancel"),
                      ),
                    )
                  : const SizedBox(key: ValueKey("empty")),
            ),
          ],
        ),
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
        stream: _searchProduct,
        builder: (context, productSnapshot) {
          if (productSnapshot.hasError) {
            return const Center(child: Text("Unable to load products"));
          }

          if (productSnapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 110,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (!productSnapshot.hasData) {
            return const Center(child: Text("Unable to load products"));
          }
          final products = productSnapshot.data!.docs;

          // latest List<QueryDocumentSnapshot<Map<String, dynamic>>>
          final filteredsearchProduct = products.where((data) {
            final product = data.data();

            final productName = (product['name'] ?? '')
                .toString()
                .toLowerCase();

            return productName.contains(_searchText);
          }).toList();

          return Column(
              children: [
                Expanded(
                  child: _searchText.isEmpty
                      ? const Center(
                          child: Text(
                            "Search for a product name",
                            style: TextStyle(fontSize: 18),
                          ),
                        )
                      : filteredsearchProduct.isEmpty
                      ? const Center(
                          child: Text(
                            "No product found",
                            style: TextStyle(fontSize: 18),
                          ),
                        )
                      : isOwner
                      ? _buildProductPage(filteredsearchProduct)

                      : _buildProduct(filteredsearchProduct) 
                ),
              ],
            );
        },
      ),
    );
  }

  
  // seller own
  Widget _buildProductPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> producsdata,
  ) {
    final theme = Theme.of(context).colorScheme;

    return ListView.builder(
      itemCount: producsdata.length,
      itemBuilder: (context, index) {
        final productdata = producsdata[index];

        final data = productdata.data();

        final name = data['name']?.toString() ?? 'Product Name';
        final imageUrl = data['coverImage']?.toString() ?? '';
        final minPrice = (data['minPrice'] as num?)?.toDouble() ?? 0.0;
        final maxPrice = (data['maxPrice'] as num?)?.toDouble() ?? minPrice;
        final stock = (data['totalStock'] as num?)?.toInt() ?? 0;
        final sales = (data['sales'] as num?)?.toInt() ?? 0;
        final status = data['status']?.toString() ?? '';

        final red = Colors.red;
        final green = Colors.green;
        final orange = Colors.orangeAccent;



        final priceText = minPrice == maxPrice
            ? 'RM ${minPrice.toStringAsFixed(2)}'
            : 'RM ${minPrice.toStringAsFixed(2)} - '
                  'RM ${maxPrice.toStringAsFixed(2)}';

        return Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: SizedBox(
                        width: 55,
                        height: 55,
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                              memCacheWidth: 300,
                              memCacheHeight: 300,
                                fit: BoxFit.cover,
                                imageUrl: imageUrl,
                              )
                            : const Icon(Icons.image_outlined, size: 35),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            priceText,
                            style: TextStyle(
                              color: theme.primary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                'Stock ($stock)',
                                style: TextStyle(
                                  color: theme.primary,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                'Sales ($sales)',
                                style: TextStyle(
                                  color: theme.primary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      status,
                      style: TextStyle(
                        color: status == 'reject' ? red : status == 'approve' ? green : orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              CupertinoPageRoute(
                                builder: (_) =>
                                    SellerEditProductPage(product: productdata),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(status == 'reject' ? 'resubmit' :
                            'Edit',
                            style: TextStyle(
                              color: theme.primary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                            _confirmPage(productdata);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'Delete',
                            style: TextStyle(
                              color: theme.primary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

 
 // not seller search result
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
                          memCacheHeight: 600,
                          memCacheWidth: 600,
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
