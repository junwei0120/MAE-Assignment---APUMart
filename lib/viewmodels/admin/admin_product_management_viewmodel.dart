// ignore_for_file: avoid_print

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Filter options for the product list.
enum ProductFilter { all, pending, approved, rejected }

/// ViewModel for the Product Management tab
/// (`views/admin/admin_product_management_page.dart`).
class AdminProductManagementViewModel extends ChangeNotifier {
  AdminProductManagementViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  ProductFilter _filter = ProductFilter.pending;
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

  /// Live stream of products filtered by status (server-side).
  Stream<QuerySnapshot<Map<String, dynamic>>> watchProducts() {
    Query<Map<String, dynamic>> query =
        _firestore.collection('products');
    if (_filter != ProductFilter.all) {
      query = query.where('status', isEqualTo: _filter.name);
    }
    return query.orderBy('createdAt', descending: true).snapshots();
  }

  /// Local search on the returned docs.
  List<QueryDocumentSnapshot<Map<String, dynamic>>> applySearch(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> products,
  ) {
    if (_searchQuery.isEmpty) return products;
    return products.where((doc) {
      final name = (doc.data()['name'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery);
    }).toList();
  }

  Future<ActionOutcome> approve(
    QueryDocumentSnapshot<Map<String, dynamic>> product,
  ) =>
      _updateStatus(product, 'approved');

  Future<ActionOutcome> reject(
    QueryDocumentSnapshot<Map<String, dynamic>> product,
  ) =>
      _updateStatus(product, 'rejected');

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
          'title': status == 'approved'
              ? 'Product Approved'
              : 'Product Rejected',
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
}