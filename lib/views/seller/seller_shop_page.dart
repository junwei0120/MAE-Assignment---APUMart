import 'dart:ui';

import 'package:apumart/views/buyer/user_page.dart';
import 'package:apumart/views/seller/seller_edit_product_page.dart';
import 'package:apumart/views/seller/seller_feedback_page.dart';
import 'package:apumart/views/seller/seller_listsubcategery_product_page.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/views/seller/seller_profile_page.dart';
import 'package:apumart/views/seller/seller_search_product_page.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart';
import 'package:apumart/views/shared/chat_room_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerShopPage extends StatefulWidget {
  final String? sellerId;
  const SellerShopPage({super.key, required this.sellerId});

  @override
  State<SellerShopPage> createState() => _SellerShopPageState();
}

class _SellerShopPageState extends State<SellerShopPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _sellerDocument;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _productsStream;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ratingStream;

  late final Future<Set<String>> _sellerProductIds;

  late final String? _sellerId;

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

  bool get isOwner => user != null && user!.uid == _sellerId;

  final TextEditingController _searchController = TextEditingController();

  int followers = 0;

  @override
  void initState() {
    _sellerId = widget.sellerId ?? user!.uid;

    _sellerDocument = _firestore
        .collection("sellers")
        .doc(_sellerId)
        .snapshots();

    _productsStream = _firestore
        .collection("products")
        .where('sellerId', isEqualTo: _sellerId)
        .snapshots();

    _sellerProductIds = _firestore
        .collection('products')
        .where('sellerId', isEqualTo: _sellerId)
        .get()
        .then((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());

    _ratingStream = _firestore.collectionGroup("reviews").snapshots();

    _tabController = TabController(length: 2, initialIndex: 0, vsync: this);
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: StreamBuilder(
          stream: _sellerDocument,
          builder: (context, sellerSnapshot) {
            if (sellerSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (sellerSnapshot.hasError) {
              return const Center(child: Text('Failed to load seller data'));
            }

            if (!sellerSnapshot.hasData || !sellerSnapshot.data!.exists) {
              return const Center(child: Text('Seller not found'));
            }

            final sellerdata = sellerSnapshot.data?.data() ?? {};

            final background = sellerdata['backgroundImage'];

            final hasBG = background != null && background['url'] != null;

            final profile = sellerdata['profileImage'];

            final hasProfile = profile != null && profile['url'] != null;

            final shopName = sellerdata['shopName'] as String;

            final theme = Theme.of(context).colorScheme;

            return StreamBuilder(
              stream: _ratingStream,
              builder: (context, psnapshot) {
                if (psnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (psnapshot.hasError) {
                  return const Center(
                    child: Text('Failed to load seller data'),
                  );
                }

                if (!psnapshot.hasData) {
                  return const Center(child: Text('product review not found'));
                }

                final reviews = psnapshot.data!.docs;

                return Builder(
                  builder: (context) {
                    return NestedScrollView(
                      headerSliverBuilder: (context, innerBoxlsScrolled) {
                        final isScrolled = innerBoxlsScrolled;
                        return [
                          SliverAppBar(
                            expandedHeight: 250,
                            pinned: true,
                            floating: false,
                            backgroundColor: Colors.transparent,
                            automaticallyImplyLeading: false,
                            toolbarHeight: 60,
                            titleSpacing: 12,
                            title: Row(
                              children: [
                                TweenAnimationBuilder<Color?>(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeInOut,
                                  tween: ColorTween(
                                    begin: Colors.white,
                                    end: isScrolled
                                        ? theme.primary
                                        : Colors.white,
                                  ),
                                  builder: (context, color, child) {
                                    return IconButton(
                                      onPressed: () =>
                                          Navigator.maybePop(context),
                                      icon: Icon(
                                        shadows: [
                                          BoxShadow(
                                            color: Colors.black,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                        Icons.arrow_back_ios_new,
                                        color: color,
                                      ),
                                    );
                                  },
                                ),

                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 250),
                                    switchInCurve: Curves.easeIn,
                                    switchOutCurve: Curves.easeOut,
                                    transitionBuilder: (child, animation) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                    child: isScrolled
                                        ? Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              IconButton(
                                                onPressed: () {
                                                  Navigator.push(
                                                    context,
                                                    CupertinoPageRoute(
                                                      builder: (_) =>
                                                          SellerSearchProductPage(sellerId: _sellerId,),
                                                    ),
                                                  );
                                                },

                                                icon: Icon(
                                                  Icons.search,
                                                  color: isScrolled
                                                      ? theme.primary
                                                      : Colors.white,
                                                  size: 25,
                                                ),
                                              ),
                                            ],
                                          )
                                        : TextField(
                                          onTap: () {
                                            Navigator.push(
                                                    context,
                                                    CupertinoPageRoute(
                                                      builder: (_) =>
                                                          SellerSearchProductPage(sellerId: _sellerId),
                                                    ),
                                                  );
                                          },
                                            controller: _searchController,
                                            readOnly: true,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'Search in shop',
                                              hintStyle: TextStyle(
                                                color: isScrolled
                                                    ? theme.primary
                                                    : Colors.white,
                                                fontSize: 13,
                                              ),
                                              prefixIcon: Icon(
                                                Icons.search,
                                                color: isScrolled
                                                    ? theme.primary
                                                    : Colors.white,
                                                size: 19,
                                              ),
                                              filled: true,
                                              fillColor: Colors.black12,
                                              contentPadding: EdgeInsets.zero,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                PopupMenuButton(
                                  position: PopupMenuPosition.under,
                                  color: Colors.transparent,
                                  elevation: 2,
                                  borderRadius: BorderRadius.circular(25),
                                  enableFeedback: true,
                                  popUpAnimationStyle: AnimationStyle(
                                    curve: Curves.easeInOut,
                                    duration: Duration(milliseconds: 500),
                                  ),
                                  icon: TweenAnimationBuilder<Color?>(
                                    duration: const Duration(milliseconds: 500),
                                    curve: Curves.easeInOut,
                                    tween: ColorTween(
                                      begin: Colors.white,
                                      end: isScrolled
                                          ? theme.primary
                                          : Colors.white,
                                    ),
                                    builder: (context, color, child) {
                                      return Icon(
                                        shadows: [
                                          BoxShadow(
                                            color: Colors.black,
                                            offset: Offset(1, 1),
                                          ),
                                        ],
                                        Icons.more_horiz,
                                        color: color,
                                      );
                                    },
                                  ),

                                  // Icon(Icons.more_horiz, color: isScrolled ? theme.primary : Colors.white,),
                                  itemBuilder: (context) => [
                                    
                                    const PopupMenuItem(
                                      value: 'goHome',
                                      child: Text(
                                        "Back to home page",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),

                                    if (isOwner)
                                      const PopupMenuItem(
                                        value: 'needHelp',
                                        child: Text(
                                          "FeedBack?",
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                  ],

                                  onSelected: (value) {
                                    if (value == 'goHome') {
                                      Navigator.pop(context);
                                      isOwner ?
                                      Navigator.pushReplacement(
                                        context,
                                        CupertinoPageRoute(
                                          builder: (_) => SellerPage(),
                                        ),
                                      )
                                      : Navigator.pushReplacement(
                                        context,
                                        CupertinoPageRoute(
                                          builder: (_) => UserPage(),
                                        ),
                                      );
                                    } else if (value == 'needHelp') {
                                      Navigator.pushReplacement(
                                        context,
                                        CupertinoPageRoute(
                                          builder: (_) => SellerFeedbackPage(),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                            scrolledUnderElevation: 0,
                            systemOverlayStyle:
                                Theme.of(context).brightness == Brightness.dark
                                ? SystemUiOverlayStyle.light
                                : SystemUiOverlayStyle.dark,
                            flexibleSpace: ClipRRect(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 25.0,
                                  sigmaY: 25.0,
                                ),
                                child: FlexibleSpaceBar(
                                  background: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      hasBG
                                          ? CachedNetworkImage(
                                              memCacheHeight: 600,
                                              memCacheWidth: 600,
                                              imageUrl: background['url'],
                                              fit: BoxFit.cover,
                                              errorWidget: (
                                                context,
                                                url,
                                                error,
                                              ) => Text("Error add Image"),
                                            )
                                          : Container(color: theme.secondary),

                                      Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.black.withValues(
                                                alpha: 0.15,
                                              ),
                                              Colors.black.withValues(
                                                alpha: 0.25,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      // seller information-------------
                                      Positioned(
                                        left: 25,
                                        right: 12,
                                        bottom: 50,
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(50),
                                              child: Container(
                                                height: 60,
                                                width: 60,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: theme.secondary,
                                                ),
                                                child: hasProfile
                                                    ? CachedNetworkImage(
                                                      memCacheHeight: 500,
                                                      memCacheWidth: 500,
                                                        imageUrl:
                                                            profile['url'],
                                                      )
                                                    : Icon(Icons.person),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  GestureDetector(
                                                    onTap: () {},
                                                    child: Row(
                                                      children: [
                                                        Flexible(
                                                          child: Text(
                                                            shopName,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 15,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                          ),
                                                        ),
                                                        Icon(
                                                          Icons.chevron_right,
                                                          color: theme.surface,
                                                          size: 18,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),

                                                  Row(
                                                    children: [
                                                      Icon(
                                                        Icons.star,
                                                        color: theme.tertiary,
                                                        size: 15,
                                                      ),
                                                      const SizedBox(width: 3),
                                                      _buildSellerRatingSummary(
                                                        reviews,
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Text(
                                                        '${sellerdata['followers'] ?? 0} Followers',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),

                                            // seller actions
                                            Column(
                                              children: [
                                                if (isOwner) ...[
                                                  OutlinedButton(
                                                    onPressed: () {
                                                      Navigator.push(
                                                        context,
                                                        CupertinoPageRoute(
                                                          builder: (_) =>
                                                              SProfilePage(),
                                                        ),
                                                      );
                                                    },
                                                    child: Text(
                                                      "Edit",
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ] else ...[
                                                  OutlinedButton(
                                                    onPressed: () async {
                                                      await _firestore
                                                          .collection("sellers")
                                                          .doc(_sellerId)
                                                          .update({
                                                            'followers':
                                                                followers++,
                                                          });
                                                    },
                                                    child: Text(
                                                      "Follow",
                                                      style: TextStyle(
                                                        color: theme.surface,
                                                      ),
                                                    ),
                                                  ),

                                                  OutlinedButton(
                                                    onPressed: () async {
                                                      final sellerID =
                                                          sellerdata['uid'];
                                                      final sellerShopName =
                                                          sellerdata['shopName'];

                                                      Navigator.push(
                                                        context,
                                                        CupertinoPageRoute(
                                                          builder: (_) =>
                                                              ChatRoomPage(
                                                                otherUserId:
                                                                    sellerID,
                                                                otherUserName:
                                                                    sellerShopName,
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                    child: Text(
                                                      "Chat",
                                                      style: TextStyle(
                                                        color: theme.surface,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 4),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _ShopTabBarDelegate(
                              TabBar(
                                controller: _tabController,
                                indicatorColor: theme.primary,
                                labelColor: theme.primary,
                                unselectedLabelColor: theme.onSurface,
                                indicatorSize: TabBarIndicatorSize.tab,
                                dividerColor: Colors.transparent,

                                tabs: const [
                                  Tab(text: 'Product'),
                                  Tab(text: 'Categories'),
                                ],
                              ),
                              theme.surface,
                            ),
                          ),
                        ];
                      },
                      body: StreamBuilder(
                        stream: _productsStream,
                        builder: (context, productSnapshot) {
                          if (productSnapshot.hasError) {
                            return Center(child: Text("data error"));
                          }

                          if (productSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(child: CircularProgressIndicator());
                          }

                          if (!productSnapshot.hasData) {
                            return Center(child: Text("Not data found"));
                          }

                          final products = productSnapshot.data!.docs;

                          return TabBarView(
                            controller: _tabController,
                            children: [
                              _buildProduct(products),
                              _buildCategories(products),
                            ],
                          );
                        },
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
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
            onTap: () {
              if(isOwner)
              {
                 Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        SellerEditProductPage(product: doc,),
                  ),
                );
              }else{
                 Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ProductDetailPage(product: Product.fromFirestore(doc)),
                  ),
                );
              }
            },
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

  Widget _buildSellerRatingSummary(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> reviews,
  ) {
    return FutureBuilder<Set<String>>(
      future: _sellerProductIds,
      builder: (context, productSnapshot) {
        if (productSnapshot.hasError) {
          return const Text(
            'Reviews unavailable',
            style: TextStyle(color: Colors.white, fontSize: 11),
          );
        }
        if (!productSnapshot.hasData) {
          return const SizedBox(
            width: 28,
            child: Text(
              '…',
              style: TextStyle(color: Colors.white, fontSize: 11),
            ),
          );
        }

        final productIds = productSnapshot.data!;
        final ratings = reviews
            .where(
              (review) =>
                  productIds.contains(review.reference.parent.parent?.id),
            )
            .map((review) => review.data()['rating'])
            .whereType<num>()
            .toList();
        if (ratings.isEmpty) {
          return const Text(
            '0.0 (0)',
            style: TextStyle(color: Colors.white, fontSize: 11),
          );
        }

        final average =
            ratings.fold<double>(
              0,
              (total, rating) => total + rating.toDouble(),
            ) /
            ratings.length;
        return Text(
          average.toStringAsFixed(1),
          style: const TextStyle(color: Colors.white, fontSize: 11),
        );
      },
    );
  }

  Widget _buildCategories(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> products,
  ) {
    // Group products by subCategoryName and count them.
    final Map<String, int> categoryCounts = {};

    for (final doc in products) {
      final data = doc.data();
      final subCategoryName =
          (data['subCategoryName'] ?? '').toString().trim();

      if (subCategoryName.isEmpty) continue;

      categoryCounts[subCategoryName] =
          (categoryCounts[subCategoryName] ?? 0) + 1;
    }

    final categories = categoryCounts.entries.toList();

     if (categories.isEmpty) {
        return Center(child: Text("No category add"),);
      }


    return ListView.builder(
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];

        return Container(
          margin: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2,vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onPrimary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black12),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: () {
                Navigator.push(context,CupertinoPageRoute(
                  builder: (_)=>SellerListsubcategeryProductPage(sellerId: _sellerId ,category: category)));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9,vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        category.key,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${category.value} products',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShopTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;

  _ShopTabBarDelegate(this.tabBar, this.backgroundColor);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(color: backgroundColor, child: tabBar);
  }

  @override
  bool shouldRebuild(covariant _ShopTabBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
