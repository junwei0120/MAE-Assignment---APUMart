import 'package:apumart/views/buyer/user_home_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:apumart/services/database/favorites_service.dart';
import 'package:apumart/models/product/product_model.dart';
import 'package:apumart/views/buyer/product_detail_page.dart'
    show ProductDetailPage;

class UFavouritePage extends StatelessWidget {
  const UFavouritePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: kPageBg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Text('Saved items', style: heading(22)),
          ),
          Expanded(
            child: StreamBuilder<Set<String>>(
              stream: FavoritesService.watchIds(),
              builder: (context, favSnap) {
                if (favSnap.hasError) {
                  return _Message(
                    'Could not load saved items: ${favSnap.error}',
                  );
                }
                if (!favSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final ids = favSnap.data!;
                if (ids.isEmpty) {
                  return const _Message(
                    'No saved items yet.\nTap the heart on anything you like.',
                  );
                }

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('products')
                      .snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return _Message('Could not load products: ${snap.error}');
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snap.data!.docs
                        .where((d) => ids.contains(d.id))
                        .map(Product.fromFirestore)
                        .toList();

                    if (items.isEmpty) {
                      return const _Message(
                        'Your saved items are no longer available.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          _FavoriteRow(product: items[i]),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteRow extends StatelessWidget {
  final Product product;
  const _FavoriteRow({required this.product});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    final p = product;
    return Container(
      decoration: BoxDecoration(
        color: theme.onPrimary,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withValues(alpha: 0.1),
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProductDetailPage(product: p),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: p.imageUrl.isEmpty
                      ? Text(p.emoji, style: const TextStyle(fontSize: 32))
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: CachedNetworkImage(
                            memCacheHeight: 350,
                            memCacheWidth: 350,
                            imageUrl: p.imageUrl,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: Text(
                                p.emoji,
                                style: const TextStyle(fontSize: 32),
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Text(
                                p.emoji,
                                style: const TextStyle(fontSize: 32),
                              ),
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
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: kInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.seller,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: kInk.withAlpha(170),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        money(p.price),
                        style: heading(16).copyWith(color: kInk),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove from saved',
                  icon: const Icon(Icons.favorite, color: kHeart),
                  onPressed: () async {
                    try {
                      await FavoritesService.toggle(p.id, true);
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not remove saved item: $error'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message(this.text);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: kInk.withAlpha(200),
            height: 1.5,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
