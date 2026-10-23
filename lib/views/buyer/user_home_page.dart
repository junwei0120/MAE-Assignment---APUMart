import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:apumart/models/product/product_model.dart';

import 'package:apumart/services/database/favorites_service.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';

class UhomePage extends StatefulWidget {
  const UhomePage({super.key});

  @override
  State<UhomePage> createState() => _UhomePageState();
}

class _UhomePageState extends State<UhomePage> {
  final TextEditingController _search = TextEditingController();
  final PageController _banner = PageController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _categoriesStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _productsStream;

  String _query = '';
  String? _categoryId;
  String? _subCategoryId;
  int _bannerIndex = 0;

  @override
  void dispose() {
    _search.dispose();
    _banner.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _categoriesStream = _firestore.collection('category').snapshots();
    _productsStream = _firestore.collection('products').snapshots();
  }

  List<Product> _visible(List<Product> products) {
    final q = _query.trim().toLowerCase();
    return products.where((p) {
      if (!p.isApproved || !p.isAvailable) return false;
      final inCategory = _categoryId == null || p.categoryId == _categoryId;
      final inSubCategory =
          _subCategoryId == null || p.subCategoryId == _subCategoryId;
      final inQuery =
          q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          p.categoryName.toLowerCase().contains(q) ||
          p.subCategoryName.toLowerCase().contains(q);
      return inCategory && inSubCategory && inQuery;
    }).toList()..sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
  }

  void _setCategory(String? id) {
    setState(() {
      _categoryId = id;
      _subCategoryId = null;
      _query = '';
      _search.clear();
    });
  }

  Future<void> _toggleFavorite(String id, bool isSaved) async {
    try {
      await FavoritesService.toggle(id, isSaved);
    } catch (error) {
      if (!mounted) return;
      _message('Could not update saved item: $error');
    }
  }

  void _message(String text) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _runPromo(Promo p, List<Category> categories) {
    if (p.categoryId != null) {
      _setCategory(p.categoryId);
    } else {
      _showAllCategories(categories);
    }
  }

  void _showAllCategories(List<Category> categories) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: kPageBg,
      builder: (sheetContext) {
        final width = MediaQuery.sizeOf(sheetContext).width;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('All categories', style: heading(21)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in categories)
                    SizedBox(
                      width: (width - 46) / 2,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.all(14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _setCategory(c.id);
                        },
                        child: Row(
                          children: [
                            Text(c.emoji, style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 10),
                            Text(c.name),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _categoriesStream,
      builder: (context, categorySnapshot) {
        if (categorySnapshot.hasError) {
          return _buildStreamError('categories', categorySnapshot.error!);
        }
        if (!categorySnapshot.hasData) {
          return _buildLoading();
        }

        final categories =
            categorySnapshot.data!.docs.map(Category.fromFirestore).toList()
              ..sort(
                (first, second) => first.name.toLowerCase().compareTo(
                  second.name.toLowerCase(),
                ),
              );

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _productsStream,
          builder: (context, productSnapshot) {
            if (productSnapshot.hasError) {
              return _buildStreamError('products', productSnapshot.error!);
            }
            if (!productSnapshot.hasData) {
              return _buildLoading();
            }

            final productDocs = productSnapshot.data!.docs;
            final products = productDocs
                .map(Product.fromFirestore)
                .toList();
            final productDataById = <String, Map<String, dynamic>>{
              for (final doc in productDocs) doc.id: doc.data(),
            };
            return StreamBuilder<Set<String>>(
              stream: FavoritesService.watchIds(),
              builder: (context, favoritesSnapshot) {
                if (favoritesSnapshot.hasError) {
                  return _buildStreamError(
                    'saved items',
                    favoritesSnapshot.error!,
                  );
                }
                if (!favoritesSnapshot.hasData) {
                  return _buildLoading();
                }
                return _buildHome(
                  categories,
                  products,
                  favoritesSnapshot.data!,
                  productDataById,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildLoading() {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  Widget _buildStreamError(String resource, Object error) {
    return 
       Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Unable to load $resource from Firebase: $error'),
        ),
      );
    
  }

  Widget _buildHome(
    List<Category> categories,
    List<Product> products,
    Set<String> favoriteIds,
    Map<String, Map<String, dynamic>> productDataById,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final items = _visible(products);
    final hasFilter =
        _categoryId != null ||
        _subCategoryId != null ||
        _query.trim().isNotEmpty;

    String feedTitle = 'Fresh on campus';
    if (_query.trim().isNotEmpty) {
      feedTitle = 'Results for "${_query.trim()}"';
    } else if (_categoryId != null) {
      final selectedCategory = categories.where(
        (category) => category.id == _categoryId,
      );
      feedTitle = selectedCategory.isEmpty
          ? 'Category'
          : selectedCategory.first.name;
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWelcomeHeader(),
                      const SizedBox(height: 18),
                      _buildSearch(scheme),
                      const SizedBox(height: 18),
                      _buildBanner(scheme, categories),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Shop by category', style: heading(19)),
                          TextButton(
                            onPressed: () => _showAllCategories(categories),
                            style: TextButton.styleFrom(foregroundColor: kInk),
                            child: const Text(
                              'See all',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _buildFeaturedCategories(scheme, categories),
                      if (_categoryId != null) ...[
                        const SizedBox(height: 12),
                        _buildSubcategoryFilter(),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              feedTitle,
                              style: heading(19),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (hasFilter)
                            TextButton(
                              onPressed: () => _setCategory(null),
                              style: TextButton.styleFrom(foregroundColor: kInk),
                              child: const Text(
                                'Clear filters',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 95,left: 15,right: 15,top: 15),
                sliver: items.isEmpty
                    ? SliverToBoxAdapter(child: _buildEmpty())
                    : SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 286,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) =>
                              _buildProductCard(
                            items[i],
                            scheme,
                            favoriteIds,
                            productDataById[items[i].id] ?? const {},
                          ),
                          childCount: items.length,
                        ),
                      ),
              ),
            ],
          ),
        
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: kSeed.withAlpha(110),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.eco_rounded, color: kInk, size: 27),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hello, campus shopper',
                  style: TextStyle(fontSize: 13, color: kInk.withAlpha(160))),
              const SizedBox(height: 3),
              Text('Find your next favourite', style: heading(19)),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kLine),
          ),
          child: const Icon(Icons.shopping_bag_outlined, color: kInk),
        ),
      ],
    );
  }

  // ---- Search bar ----
  Widget _buildSearch(ColorScheme scheme) {
    OutlineInputBorder pill(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide(color: c, width: 1.3),
    );
    return TextField(
      controller: _search,
      onChanged: (v) => setState(() {
        _query = v;
        if (v.isNotEmpty) {
          _categoryId = null;
          _subCategoryId = null;
        }
      }),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search products, books, gadgets...',
        prefixIcon: const Icon(Icons.search_rounded, color: kInk),
        suffixIcon: _query.isEmpty ? const Icon(Icons.tune_rounded, color: kInk) : IconButton(
          tooltip: 'Clear search',
          onPressed: () {
            _search.clear();
            setState(() { _query = ''; _categoryId = null; _subCategoryId = null; });
          },
          icon: const Icon(Icons.close_rounded),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        border: pill(Colors.transparent),
        enabledBorder: pill(Colors.black12),
        focusedBorder: pill(kInk),
      ),
    );
  }

  Widget _buildSubcategoryFilter() {
    final categoryId = _categoryId;
    if (categoryId == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('category')
          .doc(categoryId)
          .collection('sub-category')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Unable to load subcategories: ${snapshot.error}');
        }
        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final subcategories = snapshot.data!.docs;
        if (subcategories.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFFE3F0DA),
                side: BorderSide(color: kLine),
                label: const Text('All'),
                selected: _subCategoryId == null,
                onSelected: (_) => setState(() => _subCategoryId = null),
              ),
              const SizedBox(width: 8),
              for (final subcategory in subcategories) ...[
                ChoiceChip(
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFFE3F0DA),
                  side: BorderSide(color: kLine),
                  label: Text(
                    subcategory.data()['name']?.toString() ??
                        subcategory.data()['sub-category']?.toString() ??
                        subcategory.id,
                  ),
                  selected: _subCategoryId == subcategory.id,
                  onSelected: (_) =>
                      setState(() => _subCategoryId = subcategory.id),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        );
      },
    );
  }

  // ---- Swipeable banner with dots ----
  Widget _buildBanner(ColorScheme scheme, List<Category> categories) {
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: PageView.builder(
            controller: _banner,
            itemCount: promos.length,
            onPageChanged: (i) => setState(() => _bannerIndex = i),
            itemBuilder: (context, i) {
              final p = promos[i];
              return Container(
                padding: const EdgeInsets.all(20),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [p.bg, p.bg.withAlpha(220)],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white.withAlpha(170)),
                  boxShadow: [BoxShadow(color: kInk.withAlpha(12), blurRadius: 18, offset: const Offset(0, 8))],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Transform.rotate(
                        angle: 0.14,
                        child: Text(
                          p.emoji,
                          style: const TextStyle(fontSize: 76),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title,
                                maxLines: 2,
                                style: heading(23).copyWith(color: p.fg, height: 1.12),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                p.subtitle,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.fg.withAlpha(230),
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () => _runPromo(p, categories),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.ctaBg,
                            foregroundColor: p.ctaFg,
                            visualDensity: VisualDensity.compact,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                          ),
                          child: Text(
                            p.cta,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(promos.length, (i) {
            final on = i == _bannerIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3.5),
              width: on ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: on ? kInk : kInk.withAlpha(60),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ---- Featured categories row ----
  Widget _buildFeaturedCategories(
    ColorScheme scheme,
    List<Category> categories,
  ) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _categoryId == category.id;
          return SizedBox(
            width: 96,
            child: Material(
              color: isSelected ? const Color(0xFFE3F0DA) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _setCategory(isSelected ? null : category.id),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: isSelected ? kSeed : kLine),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(category.emoji, style: const TextStyle(fontSize: 25)),
                      const SizedBox(height: 5),
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: kInk,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---- Product card (image, heart, 3 text lines) ----
  Widget _buildProductCard(
    Product p,
    ColorScheme scheme,
    Set<String> favoriteIds,
    Map<String, dynamic> rawData,
  ) {
    final saved = favoriteIds.contains(p.id);
    final offerPrice = _readOfferPrice(rawData);
    final hasOffer = offerPrice != null &&
        offerPrice > 0 &&
        offerPrice < p.price;
    final stock = _readStock(rawData);
    final stockLabel = stock == null
        ? null
        : stock <= 0
            ? 'Out of stock'
            : stock <= 5
                ? 'Only $stock left'
                : '$stock in stock';

                final theme = Theme.of(context).colorScheme;
    return Container(
       decoration: BoxDecoration(
                             color: theme.onPrimary,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.grey.withValues(alpha: 0.15),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12.withValues(alpha: 0.12),
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          // side: BorderSide(color: kLine),
        ),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProductDetailPage(product: p),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        color: p.bg,
                        child: p.imageUrl.isEmpty
                            ? Text(p.emoji, style: const TextStyle(fontSize: 52))
                            : CachedNetworkImage(
                                imageUrl: p.imageUrl,
                                memCacheHeight: 600,
                                memCacheWidth: 600,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Center(
                                  child: Text(
                                    p.emoji,
                                    style: const TextStyle(fontSize: 52),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Center(
                                  child: Text(
                                    p.emoji,
                                    style: const TextStyle(fontSize: 52),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    if (stockLabel != null)
                      Positioned(
                        left: 9,
                        top: 9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: stock != null && stock <= 5
                                ? const Color(0xFFFFF0E8)
                                : Colors.white.withAlpha(235),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            stockLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: stock != null && stock <= 5
                                  ? const Color(0xFFB54724)
                                  : kInk,
                            ),
                          ),
                        ),
                      ),
                    if (hasOffer)
                      Positioned(
                        left: 9,
                        bottom: 9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD94F45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${((p.price - offerPrice) / p.price * 100).round()}% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Semantics(
                        button: true,
                        label: saved ? 'Remove from saved' : 'Save item',
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _toggleFavorite(p.id, saved),
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                saved ? Icons.favorite : Icons.favorite_border,
                                size: 19,
                                color: saved ? kHeart : kInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: kInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            money(hasOffer ? offerPrice : p.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: heading(17).copyWith(
                              color: const Color(0xFF315C36),
                            ),
                          ),
                        ),
                        if (hasOffer) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              money(p.price),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: kInk.withAlpha(140),
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    _buildRatingSummary(p),
                    const SizedBox(height: 2),
                    Text(
                      '${p.seller} · ${p.categoryName}'
                      '${p.subCategoryName.isEmpty ? '' : ' / ${p.subCategoryName}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: kInk.withAlpha(170)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingSummary(Product product) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('products')
          .doc(product.id)
          .collection('reviews')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Reviews unavailable',
            maxLines: 1,
            style: TextStyle(fontSize: 11, color: kInk.withAlpha(150)),
          );
        }
        if (!snapshot.hasData) {
          return const SizedBox(height: 16);
        }

        final ratings = snapshot.data!.docs
            .map((review) => review.data()['rating'])
            .whereType<num>()
            .toList();
        if (ratings.isEmpty) {
          return Text(
            'No reviews yet',
            maxLines: 1,
            style: TextStyle(fontSize: 11, color: kInk.withAlpha(150)),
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
              style: TextStyle(fontSize: 11, color: kInk.withAlpha(180)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 10),
      child: Column(
        children: [
          Text(
            'Nothing matches yet',
            style: heading(18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Try another word or category.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kInk.withAlpha(190), height: 1.5),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _setCategory(null),
            style: FilledButton.styleFrom(
              backgroundColor: kInk,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }
}

const Color kPageBg = Color(0xFFF6F8F4);
const Color kLine = Color(0xFFE5EAE2);
const Color kInk = Color(0xFF203128);
const Color kSeed = Color(0xFFB8D9A6);
const Color kHeart = Color(0xFFE85D75);

TextStyle heading(double size) => TextStyle(
  color: kInk,
  fontSize: size,
  fontWeight: FontWeight.w700,
  height: 1.15,
);

double? _readOfferPrice(Map<String, dynamic> data) {
  for (final key in [
    'offerPrice',
    'offer_price',
    'discountPrice',
    'discountedPrice',
    'salePrice',
  ]) {
    final value = data[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
  }
  return null;
}

int? _readStock(Map<String, dynamic> data) {
  for (final key in [
    'stock',
    'stockQuantity',
    'quantity',
    'availableStock',
    'totalStock',
  ]) {
    final value = data[key];
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
  }
  return null;
}

String money(double value) => 'RM ${value.toStringAsFixed(2)}';

class Category {
  const Category({required this.id, required this.name, required this.emoji});

  final String id;
  final String name;
  final String emoji;

  factory Category.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final name = data['category']?.toString() ?? document.id;
    return Category(id: document.id, name: name, emoji: categoryEmoji(name));
  }
}

class Promo {
  const Promo({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.cta,
    required this.bg,
    required this.fg,
    required this.ctaBg,
    required this.ctaFg,
    this.categoryId,
  });

  final String title;
  final String subtitle;
  final String emoji;
  final String cta;
  final Color bg;
  final Color fg;
  final Color ctaBg;
  final Color ctaFg;
  final String? categoryId;
}

const promos = <Promo>[
  Promo(
    title: 'Find your next campus essential',
    subtitle: 'Discover student-loved items from the community.',
    emoji: '🛍️',
    cta: 'Browse categories',
    bg: Color(0xFFE5F0DC),
    fg: Color(0xFF203128),
    ctaBg: Color(0xFF203128),
    ctaFg: Colors.white,
  ),
  Promo(
    title: 'Give good things a second life',
    subtitle: 'Shop pre-loved items from around campus.',
    emoji: '🌱',
    cta: 'Explore now',
    bg: Color(0xFFFFE9D6),
    fg: Color(0xFF4A3425),
    ctaBg: Color(0xFF4A3425),
    ctaFg: Colors.white,
  ),
];
