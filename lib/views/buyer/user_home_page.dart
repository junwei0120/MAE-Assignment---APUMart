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

            final products = productSnapshot.data!.docs
                .map(Product.fromFirestore)
                .toList();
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
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Unable to load $resource from Firebase: $error'),
        ),
      ),
    );
  }

  Widget _buildHome(
    List<Category> categories,
    List<Product> products,
    Set<String> favoriteIds,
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
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 80),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSearch(scheme),
                      const SizedBox(height: 16),
                      _buildBanner(scheme, categories),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Featured categories', style: heading(19)),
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
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                sliver: items.isEmpty
                    ? SliverToBoxAdapter(child: _buildEmpty())
                    : SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 262,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) =>
                              _buildProductCard(items[i], scheme, favoriteIds),
                          childCount: items.length,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Search bar ----
  Widget _buildSearch(ColorScheme scheme) {
    OutlineInputBorder pill(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: c, width: 1.5),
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
        hintText: 'Search books, gadgets, dorm gear',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: pill(Colors.transparent),
        enabledBorder: pill(Colors.transparent),
        focusedBorder: pill(kSeed),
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
          .collection('subcategory')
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
                label: const Text('All'),
                selected: _subCategoryId == null,
                onSelected: (_) => setState(() => _subCategoryId = null),
              ),
              const SizedBox(width: 8),
              for (final subcategory in subcategories) ...[
                ChoiceChip(
                  label: Text(
                    subcategory.data()['subcategory']?.toString() ??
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
          height: 176,
          child: PageView.builder(
            controller: _banner,
            itemCount: promos.length,
            onPageChanged: (i) => setState(() => _bannerIndex = i),
            itemBuilder: (context, i) {
              final p = promos[i];
              return Container(
                padding: const EdgeInsets.all(18),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(22),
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
                          style: const TextStyle(fontSize: 70),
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
                                style: heading(22).copyWith(color: p.fg),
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
                            padding: const EdgeInsets.symmetric(horizontal: 16),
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

  // ---- Featured categories row (4 cells) ----
  Widget _buildFeaturedCategories(
    ColorScheme scheme,
    List<Category> categories,
  ) {
    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _categoryId == category.id;
          return SizedBox(
            width: 90,
            child: Material(
              color: isSelected ? kSeed.withAlpha(110) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _setCategory(isSelected ? null : category.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        category.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: kInk,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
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
  ) {
    final saved = favoriteIds.contains(p.id);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                      alignment: Alignment.center,
                      child: p.imageUrl.isEmpty
                          ? Text(p.emoji, style: const TextStyle(fontSize: 52))
                          : CachedNetworkImage(
                              imageUrl: p.imageUrl,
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
                            width: 34,
                            height: 34,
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
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    money(p.price),
                    style: heading(17).copyWith(color: kInk),
                  ),
                  const SizedBox(height: 2),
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

const Color kPageBg = Color(0xFFF5F7F3);
const Color kInk = Color(0xFF203128);
const Color kSeed = Color(0xFFB8D9A6);
const Color kHeart = Color(0xFFE85D75);

TextStyle heading(double size) => TextStyle(
  color: kInk,
  fontSize: size,
  fontWeight: FontWeight.w700,
  height: 1.15,
);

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
