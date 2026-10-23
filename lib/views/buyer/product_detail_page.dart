import 'dart:ui';

import 'package:apumart/services/database/cart_service.dart';
import 'package:apumart/services/database/review_service.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/user_cart_page.dart';
import 'package:apumart/widgets/fullscreen_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.product,
    this.reviewOrderId,
    this.initialReviewRating = 5,
    this.initialVariantIndex = 0,
  });

  final Product product;
  final String? reviewOrderId;
  final int initialReviewRating;
  final int initialVariantIndex;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late int _selectedVariant;
  bool _isSaving = false;
  int _rating = 5;
  bool _reviewSubmitted = false;
  final _reviewController = TextEditingController();

  Product get _product => widget.product;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialReviewRating.clamp(1, 5);
    _selectedVariant = widget.product.variants.isEmpty
        ? 0
        : widget.initialVariantIndex.clamp(
            0,
            widget.product.variants.length - 1,
          );
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  ProductVariant get _variant {
    if (_product.variants.isEmpty) {
      return ProductVariant(
        label: 'Standard',
        price: _product.price,
        stock: _product.totalStock,
      );
    }
    return _product.variants[_selectedVariant];
  }

  Future<void> _addToCart({required bool buyNow}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      await CartService.addItem(
        productId: _product.id,
        title: _product.title,
        imageUrl: _product.imageUrl,
        seller: _product.seller,
        sellerId: _product.sellerId,
        variant: _variant.label,
        variantIndex: _selectedVariant,
        price: _variant.price,
        stock: _variant.stock,
      );
      if (!mounted) return;

      if (buyNow) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => UCartPage(
              initialSelectedItemIds: {'${_product.id}_$_selectedVariant'},
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Theme.of(context).colorScheme.surface,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              duration: const Duration(seconds: 3),
              content: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_product.title} added to your cart.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const UCartPage(),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                    child: const Text('View cart'),
                  ),
                ],
              ),
            ),
          );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not add item: $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _submitReview() async {
    final orderId = widget.reviewOrderId;
    if (orderId == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ReviewService.submitReview(
        orderId: orderId,
        productId: _product.id,
        productTitle: _product.title,
        rating: _rating,
        comment: _reviewController.text,
      );
      if (!mounted) return;
      setState(() {
        _reviewSubmitted = true;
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themee = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final product = _product;
    final photos = product.images.isEmpty
        ? (product.imageUrl.isEmpty ? <String>[] : [product.imageUrl])
        : product.images;
    final canBuy = product.isAvailable && _variant.stock > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F3),
       appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        foregroundColor: themee.primary,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text('Product details'),
        centerTitle: true,
         actions: [
          IconButton(
            tooltip: 'Open cart',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const UCartPage())),
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              decoration: BoxDecoration(
                color: themee.surface.withValues(alpha: 0.1),
                border: Border(
                  bottom: BorderSide(
                    color: themee.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            SizedBox(
              height: 300,
              child: PageView.builder(
                  itemCount: photos.isEmpty ? 1 : photos.length,
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      color: product.bg,
                      alignment: Alignment.center,
                      child: photos.isEmpty
                          ? Text(
                              product.emoji,
                              style: const TextStyle(fontSize: 80),
                            )
                          : CachedNetworkImage(
                              memCacheHeight: 600,
                              memCacheWidth: 600,
                                imageUrl: photos[index],
                                width: double.infinity,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Center(
                                  child: Text(
                                    product.emoji,
                                    style: const TextStyle(fontSize: 60),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Center(
                                  child: Text(
                                    product.emoji,
                                    style: const TextStyle(fontSize: 60),
                                  ),
                                ),
                              ),
                          
                    ),
                  ),
                ),
            ),
            const SizedBox(height: 18),
            Text(
              product.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              money(_variant.price),
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${product.seller} · ${product.categoryName}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            if (product.variants.length > 1) ...[
              Text('Options', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 0; index < product.variants.length; index++)
                    ChoiceChip(
                      label: Text(
                        '${product.variants[index].label} · '
                        '${money(product.variants[index].price)}',
                      ),
                      selected: _selectedVariant == index,
                      onSelected: product.variants[index].stock > 0
                          ? (_) => setState(() => _selectedVariant = index)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              _variant.stock > 0
                  ? '${_variant.stock} available'
                  : 'Out of stock',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _variant.stock > 0
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 22),
            Text('Description', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              product.description.isEmpty
                  ? 'The seller has not added a description.'
                  : product.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 22),
            _buildReviews(theme),
            if (widget.reviewOrderId != null && !_reviewSubmitted) ...[
              const SizedBox(height: 22),
              Text('Write a review', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                children: List.generate(
                  5,
                  (index) => IconButton(
                    tooltip: '${index + 1} star${index == 0 ? '' : 's'}',
                    onPressed: () => setState(() => _rating = index + 1),
                    icon: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber.shade700,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: _reviewController,
                minLines: 3,
                maxLines: 5,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                onEditingComplete: () => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: 'Share your experience with this item',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _isSaving ? null : _submitReview,
                child: Text(_isSaving ? 'Submitting…' : 'Submit review'),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canBuy && !_isSaving
                        ? () => _addToCart(buyNow: false)
                        : null,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Add to cart'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: canBuy && !_isSaving
                        ? () => _addToCart(buyNow: true)
                        : null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _isSaving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Buy now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviews(ThemeData theme) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(_product.id)
          .collection('reviews')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Could not load reviews: ${snapshot.error}');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final reviews = snapshot.data!.docs;
        final ratings = reviews
            .map((review) => review.data()['rating'])
            .whereType<num>()
            .toList();
        final average = ratings.isEmpty
            ? 0.0
            : ratings.fold<double>(
                    0,
                    (total, rating) => total + rating.toDouble(),
                  ) /
                  ratings.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer reviews', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber.shade700, size: 20),
                const SizedBox(width: 4),
                Text(
                  ratings.isEmpty
                      ? 'No ratings yet'
                      : '${average.toStringAsFixed(1)} · ${ratings.length} '
                            'review${ratings.length == 1 ? '' : 's'}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Be the first to review this item.'),
              )
            else
              for (final review in reviews) _ReviewTile(data: review.data()),
          ],
        );
      },
    );
  }
}

String money(double value) => 'RM ${value.toStringAsFixed(2)}';

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final ratingValue = data['rating'];
    final rating = ratingValue is num ? ratingValue.toInt().clamp(0, 5) : 0;
    final userName = data['userName']?.toString() ?? 'APUMart user';
    final comment = data['comment']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  userName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              ...List.generate(
                rating,
                (_) => Icon(Icons.star, size: 16, color: Colors.amber.shade700),
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[const SizedBox(height: 4), Text(comment)],
          const Divider(height: 20),
        ],
      ),
    );
  }
}
