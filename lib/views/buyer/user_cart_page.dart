import 'package:apumart/services/database/cart_service.dart';
import 'package:apumart/views/buyer/checkout_page.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UCartPage extends StatefulWidget {
  const UCartPage({super.key, this.initialSelectedItemIds = const {}});

  final Set<String> initialSelectedItemIds;

  @override
  State<UCartPage> createState() => _UCartPageState();
}

class _UCartPageState extends State<UCartPage> {
  final Set<String> _selectedIds = {};
  bool _selectAll = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _selectedIds.addAll(widget.initialSelectedItemIds);
  }

  Future<void> _changeQuantity(String itemId, int quantity) async {
    try {
      await CartService.setQuantity(itemId, quantity);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not update quantity: $error');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openProductDetails(
    QueryDocumentSnapshot<Map<String, dynamic>> cartItem,
  ) async {
    final productId = cartItem.data()['productId']?.toString() ?? '';
    if (productId.isEmpty) {
      _showMessage('Product details are unavailable for this cart item.');
      return;
    }

    try {
      final productSnapshot = await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .get();
      if (!mounted) return;
      if (!productSnapshot.exists) {
        _showMessage('This product is no longer available.');
        return;
      }

      final productData = productSnapshot.data();
      if (productData == null) {
        _showMessage('Could not load this product’s details.');
        return;
      }
      final variantIndexValue = cartItem.data()['variantIndex'];
      final variantIndex = variantIndexValue is num
          ? variantIndexValue.toInt()
          : 0;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailPage(
            product: Product.fromData(productSnapshot.id, productData),
            initialVariantIndex: variantIndex,
          ),
        ),
      );
    } catch (error) {
      if (mounted) _showMessage('Could not open product details: $error');
    }
  }

  Future<void> _clearAll() async {
    setState(() => _busy = true);
    try {
      await CartService.clearItems();
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectAll = false;
      });
    } catch (error) {
      if (mounted) _showMessage('Could not clear cart: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkout(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> items,
  ) async {
    final selected = items
        .where((item) => _selectedIds.contains(item.id))
        .toList();
    if (selected.isEmpty) {
      _showMessage('Select at least one item to check out.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CheckoutPage(items: selected)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 10,
                ),
                child: const Text(
                  'My cart',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: TextButton(
                  onPressed: _busy ? null : _clearAll,
                  child: const Text('Clear all'),
                ),
              ),
            ],
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: CartService.watchItems(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load your cart: ${snapshot.error}',
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final items = snapshot.data!.docs;
                _selectedIds.removeWhere(
                  (id) => !items.any((item) => item.id == id),
                );
                if (_selectAll) {
                  _selectedIds.addAll(items.map((item) => item.id));
                }
                if (items.isEmpty) {
                  return const Center(child: Text('Your cart is empty.'));
                }

                final grouped =
                    <
                      String,
                      List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    >{};
                for (final item in items) {
                  final data = item.data();
                  final sellerId = data['sellerId']?.toString() ?? '';
                  final sellerName = data['seller']?.toString() ?? 'Seller';
                  final key = sellerId.isEmpty ? sellerName : sellerId;
                  grouped.putIfAbsent(key, () => []).add(item);
                }

                final selectedItems = items
                    .where((item) => _selectedIds.contains(item.id))
                    .toList();
                final total = selectedItems.fold<double>(0, (subtotal, item) {
                  final data = item.data();
                  final price = data['price'];
                  final quantity = data['quantity'];
                  return subtotal +
                      (price is num ? price.toDouble() : 0) *
                          (quantity is num ? quantity.toInt() : 1);
                });
                final allSelected = items.every(
                  (item) => _selectedIds.contains(item.id),
                );
                final theme = Theme.of(context).colorScheme;
                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        children: [
                          for (final group in grouped.values)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.onPrimary,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: Colors.grey.withValues(alpha: 0.15),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black12.withValues(
                                        alpha: 0.1,
                                      ),
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Card(
                                  clipBehavior: Clip.antiAlias,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  child: Column(
                                    children: [
                                      ListTile(
                                        dense: true,
                                        leading: const Icon(
                                          Icons.storefront_outlined,
                                        ),
                                        title: Text(
                                          group.first
                                                  .data()['seller']
                                                  ?.toString() ??
                                              'Seller',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const Divider(height: 1),
                                      for (final item in group)
                                        _buildCartItem(item),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: 110,
                        left: 10,
                        right: 10,
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: allSelected,
                                onChanged: (value) {
                                  setState(() {
                                    _selectAll = value ?? false;
                                    if (_selectAll) {
                                      _selectedIds.addAll(
                                        items.map((item) => item.id),
                                      );
                                    } else {
                                      _selectedIds.clear();
                                    }
                                  });
                                },
                              ),
                              const Text('Select all'),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${selectedItems.length} item(s) selected',
                                  ),
                                  Text(
                                    'RM ${total.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 17,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              FilledButton(
                                onPressed: selectedItems.isEmpty || _busy
                                    ? null
                                    : () => _checkout(items),
                                child: const Text('Check out'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final price = data['price'] is num
        ? (data['price'] as num).toDouble()
        : 0.0;
    final quantity = data['quantity'] is num
        ? (data['quantity'] as num).toInt()
        : 1;
    final imageUrl = data['imageUrl']?.toString() ?? '';
    final selected = _selectedIds.contains(document.id);

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Checkbox(
            value: selected,
            onChanged: (value) {
              setState(() {
                if (value == true) {
                  _selectedIds.add(document.id);
                } else {
                  _selectedIds.remove(document.id);
                  _selectAll = false;
                }
              });
            },
          ),
          InkWell(
            onTap: () => _openProductDetails(document),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF1E8),
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageUrl.isEmpty
                  ? const Icon(Icons.shopping_bag_outlined)
                  : CachedNetworkImage(
                      memCacheHeight: 350,
                      memCacheWidth: 350,
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => _openProductDetails(document),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['title']?.toString() ?? 'Product',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        data['variant']?.toString() ?? 'Standard',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text('RM ${price.toStringAsFixed(2)}'),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          _changeQuantity(document.id, quantity - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$quantity'),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          _changeQuantity(document.id, quantity + 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove item',
            onPressed: () async {
              try {
                await CartService.removeItem(document.id);
                if (mounted) {
                  setState(() => _selectedIds.remove(document.id));
                }
              } catch (error) {
                if (mounted) _showMessage('Could not remove item: $error');
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}
