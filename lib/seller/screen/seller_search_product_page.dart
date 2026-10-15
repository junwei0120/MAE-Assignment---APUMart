// ignore_for_file: use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:apumart/seller/screen/seller_edit_product_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerSearchProductPage extends StatefulWidget {
  const SellerSearchProductPage({super.key});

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

    _searchProduct = _firestore
        .collection("products")
        .where('sellerId', isEqualTo: user!.uid)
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
                      : _buildProductPage(filteredsearchProduct),
                ),
              ],
            );
        },
      ),
    );
  }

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
}
