// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AdminAnalyticsViewModel extends ChangeNotifier {
  AdminAnalyticsViewModel({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  bool _loading = true;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  // KPI Stats
  int newUsers = 0;
  int newProducts = 0;
  int totalUsers = 0;
  int complaints = 0;

  // Revenue
  double totalRevenue = 0.0;
  int ordersCount = 0;

  // Top Categories (Category Name -> Percentage)
  final List<MapEntry<String, double>> topCategories = [];

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final monthTs = Timestamp.fromDate(startOfMonth);

      // 1. Fetch aggregate counts
      final results = await Future.wait([
        _firestore.collection('users').count().get(),
        _firestore
            .collection('users')
            .where('createAt', isGreaterThanOrEqualTo: monthTs)
            .count()
            .get(),
        _firestore
            .collection('products')
            .where('createdAt', isGreaterThanOrEqualTo: monthTs)
            .count()
            .get(),
        _firestore
            .collection('complaints')
            .where('status', isEqualTo: 'open')
            .count()
            .get(),
      ]);

      totalUsers = results[0].count ?? 0;
      newUsers = results[1].count ?? 0;
      newProducts = results[2].count ?? 0;
      complaints = results[3].count ?? 0;

      // 2. Fetch Revenue & Order Data
      final ordersSnap = await _firestore
          .collection('orders')
          .where('paymentStatus', isEqualTo: 'paid')
          .get();

      ordersCount = ordersSnap.docs.length;
      totalRevenue = ordersSnap.docs.fold<double>(0.0, (sum, doc) {
        final total = doc.data()['total'];
        return sum + (total is num ? total.toDouble() : 0);
      });

      // 3. Calculate Top Categories
      // Step A: Gather all product IDs from all order items
      final Set<String> productIds = {};
      for (final doc in ordersSnap.docs) {
        final rawItems = doc.data()['items'];
        if (rawItems is List) {
          for (final item in rawItems.whereType<Map>()) {
            final pId = item['productId']?.toString();
            if (pId != null && pId.isNotEmpty) {
              productIds.add(pId);
            }
          }
        }
      }

      // Step B: Fetch the product documents to get their category names
      final Map<String, String> productToCategory = {};
      if (productIds.isNotEmpty) {
        // Firestore 'in' queries are limited to 30 items.
        // If you have more, you'd need to chunk this. For now, we'll chunk.
        final chunks = <List<String>>[];
        final idList = productIds.toList();
        for (var i = 0; i < idList.length; i += 30) {
          chunks.add(
            idList.sublist(i, i + 30 > idList.length ? idList.length : i + 30),
          );
        }

        for (final chunk in chunks) {
          final productsSnap = await _firestore
              .collection('products')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();

          for (final pDoc in productsSnap.docs) {
            final data = pDoc.data();
            // Try categoryName first, fallback to categoryId
            final catName =
                data['categoryName']?.toString() ??
                data['categoryId']?.toString() ??
                'Other';
            productToCategory[pDoc.id] = catName;
          }
        }
      }

      // Step C: Count categories based on order quantities
      final categoryCounts = <String, int>{};
      for (final doc in ordersSnap.docs) {
        final rawItems = doc.data()['items'];
        if (rawItems is List) {
          for (final item in rawItems.whereType<Map>()) {
            final pId = item['productId']?.toString() ?? '';
            final catName = productToCategory[pId] ?? 'Other';

            final qtyValue = item['quantity'];
            final qty = qtyValue is num ? qtyValue.toInt() : 1;

            categoryCounts.update(catName, (v) => v + qty, ifAbsent: () => qty);
          }
        }
      }

      // Step D: Calculate percentages and sort
      final totalItems = categoryCounts.values.fold<int>(0, (a, b) => a + b);
      final sorted = categoryCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      topCategories.clear();
      topCategories.addAll(
        sorted.take(4).map((e) {
          final percent = totalItems == 0 ? 0.0 : (e.value / totalItems) * 100;
          return MapEntry(e.key, percent);
        }),
      );
    } catch (e) {
      _error = e.toString();
      print('AdminAnalytics.load error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
