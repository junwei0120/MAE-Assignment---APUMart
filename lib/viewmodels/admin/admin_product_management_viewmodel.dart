// ignore_for_file: avoid_print

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum ProductFilter { all, pending, approved, rejected }

class AdminProductManagementViewModel extends ChangeNotifier {
  AdminProductManagementViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  ProductFilter _filter = ProductFilter.all;
  ProductFilter get filter => _filter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _busy = false;
  bool get busy => _busy;

  void setFilter(ProductFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value.trim().toLowerCase();
    notifyListeners();
  }

  /// Fetch ALL products (avoids index error), then filter locally.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchProducts() {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Apply filter + search locally.
  List<QueryDocumentSnapshot<Map<String, dynamic>>> applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> products,
  ) {
    return products.where((doc) {
      final data = doc.data();
      final status = (data['status'] ?? 'pending').toString().toLowerCase();

      // 1. Filter by status
      if (_filter != ProductFilter.all && status != _filter.name) {
        return false;
      }

      // 2. Filter by search query
      if (_searchQuery.isEmpty) return true;
      final name = (data['name'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery);
    }).toList();
  }

  // ------------------------------------------------------------------
  // Approve / Reject (unchanged)
  // ------------------------------------------------------------------
  Future<ActionOutcome> approve(
    QueryDocumentSnapshot<Map<String, dynamic>> product,
  ) => _updateStatus(product, 'approved');

  Future<ActionOutcome> reject(
    QueryDocumentSnapshot<Map<String, dynamic>> product,
  ) => _updateStatus(product, 'rejected');

  Future<ActionOutcome> _updateStatus(
    QueryDocumentSnapshot<Map<String, dynamic>> product,
    String status,
  ) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    try {
      final data = product.data();
      final sellerId = data['sellerId']?.toString() ?? '';
      final name = data['name']?.toString() ?? 'Untitled';

      await _firestore.collection('products').doc(product.id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (sellerId.isNotEmpty) {
        await _firestore
            .collection('notification')
            .doc(sellerId)
            .collection('items')
            .add({
          'uid': sellerId,
          'title': status == 'approved' ? 'Product Approved' : 'Product Rejected',
          'message': status == 'approved'
              ? 'Your product "$name" has been approved.'
              : 'Your product "$name" has been rejected. Please review and resubmit.',
          'type': 'product_$status',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return const ActionOutcome(success: true);
    } catch (e) {
      print('update product status error: $e');
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------
  // Categories
  // ------------------------------------------------------------------
  Future<ActionOutcome> createCategory(String name) async {
    if (name.trim().isEmpty) {
      return const ActionOutcome(error: 'Category name cannot be empty');
    }
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    try {
      final slug = name.trim().toLowerCase().replaceAll(' ', '-');
      final existing = await _firestore.collection('category').doc(slug).get();
      if (existing.exists) {
        return ActionOutcome(error: 'Category "$name" already exists');
      }
      await _firestore.collection('category').doc(slug).set({
        'category': name.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return const ActionOutcome(success: true);
    } catch (e) {
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCategories() {
    return _firestore.collection('category').snapshots();
  }
}