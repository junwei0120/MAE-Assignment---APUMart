import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Product {
  const Product({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.categoryName,
    required this.seller,
    required this.price,
    required this.imageUrl,
    required this.isAvailable,
    required this.isApproved,
    required this.createdAt,
    required this.emoji,
    required this.bg,
    this.description = '',
    this.sellerId = '',
    this.subCategoryId = '',
    this.subCategoryName = '',
    this.images = const [],
    this.variants = const [],
    this.totalStock = 0,
  });

  final String id;
  final String title;
  final String categoryId;
  final String categoryName;
  final String seller;
  final double price;
  final String imageUrl;
  final bool isAvailable;
  final bool isApproved;
  final DateTime? createdAt;
  final String emoji;
  final Color bg;
  final String description;
  final String sellerId;
  final String subCategoryId;
  final String subCategoryName;
  final List<String> images;
  final List<ProductVariant> variants;
  final int totalStock;

  factory Product.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) => Product.fromData(document.id, document.data());

  factory Product.fromData(String id, Map<String, dynamic> data) {
    final categoryName = data['categoryName']?.toString() ?? '';
    final totalStockValue = data['totalStock'];
    final rawVariants = data['attributes'];
    final variants = rawVariants is List
        ? rawVariants.whereType<Map>().map(ProductVariant.fromMap).toList()
        : <ProductVariant>[];
    final variantStockTotal = variants.fold<int>(
      0,
      (total, variant) => total + variant.stock,
    );
    final totalStock = totalStockValue is num
        ? totalStockValue.toInt()
        : variantStockTotal;
    final rawImages = data['images'];
    final images = rawImages is List
        ? rawImages.whereType<String>().where((url) => url.isNotEmpty).toList()
        : <String>[];
    final coverImage = data['coverImage']?.toString() ?? '';
    if (images.isEmpty && coverImage.isNotEmpty) images.add(coverImage);
    final attributePrices = variants.map((variant) => variant.price).toList();
    final storedPrice = data['minPrice'];
    final price = storedPrice is num
        ? storedPrice.toDouble()
        : attributePrices.isEmpty
        ? 0.0
        : attributePrices.reduce((a, b) => a < b ? a : b);
    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : rawCreatedAt is DateTime
        ? rawCreatedAt
        : null;

    return Product(
      id: id,
      title: data['name']?.toString() ?? data['brand']?.toString() ?? 'Item',
      categoryId: data['categoryId']?.toString() ?? '',
      categoryName: categoryName.isEmpty ? 'Campus item' : categoryName,
      seller:
          data['shopName']?.toString() ??
          'Campus seller',
      price: price,
      imageUrl: coverImage,
      isAvailable: data['isAvailable'] != false && totalStock > 0,
      isApproved: data['status'] == 'approved',
      createdAt: createdAt,
      emoji: categoryEmoji(categoryName),
      bg: const Color(0xFFEAF1E8),
      description: data['description']?.toString() ?? '',
      sellerId: data['sellerId']?.toString() ?? '',
      subCategoryId: data['subCategoryId']?.toString() ?? '',
      subCategoryName: data['subCategoryName']?.toString() ?? '',
      images: images,
      variants: variants,
      totalStock: totalStock,
    );
  }
}

class ProductVariant {
  const ProductVariant({
    required this.label,
    required this.price,
    required this.stock,
  });

  final String label;
  final double price;
  final int stock;

  factory ProductVariant.fromMap(Map<dynamic, dynamic> data) {
    final offerPrice = data['offerPrice'];
    final originalPrice = data['originalPrice'];
    final price = offerPrice is num
        ? offerPrice.toDouble()
        : originalPrice is num
        ? originalPrice.toDouble()
        : 0.0;
    final rawStock = data['stock'];
    return ProductVariant(
      label: data['attributeItem']?.toString() ?? 'Standard',
      price: price,
      stock: rawStock is num ? rawStock.toInt() : 0,
    );
  }
}

String categoryEmoji(String category) {
  final value = category.toLowerCase();
  if (value.contains('medicine') ||
      value.contains('medical') ||
      value.contains('pharmacy')) {
    return '💊';
  }
  if (value.contains('image') ||
      value.contains('picture') ||
      value.contains('ticket') ||
      value.contains('photo')) {
    return '🖼️';
  }
  if (value.contains('books')) return '📚';
  if (value.contains('electronic') || value.contains('gadget')) return '📱';
  if (value.contains('clothes') || value.contains('fashion')) return '👕';
  if (value.contains('home') || value.contains('dorm')) return '🪴';
  if (value.contains('sport')) return '⚽';
  if (value.contains('shoes')) return '👟'; 
  if (value.contains('bags')) return '👜'; 
  if (value.contains('watches')) return '⌚'; 
  if (value.contains('Cameras')) return '📷';
  return '🛍️';
}
