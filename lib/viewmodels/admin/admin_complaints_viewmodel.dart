// ignore_for_file: avoid_print

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Filter options for the complaints list.
enum ComplaintFilter { all, open, resolved }

class AdminComplaintsViewModel extends ChangeNotifier {
  AdminComplaintsViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  bool _busy = false;
  bool get busy => _busy;

  // --- Filter & Search State ---
  ComplaintFilter _filter = ComplaintFilter.all;
  ComplaintFilter get filter => _filter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void setFilter(ComplaintFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value.trim().toLowerCase();
    notifyListeners();
  }

  /// Live stream of complaints, newest first.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchComplaints() {
    return _firestore
        .collection('complaints')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Applies the current filter and search query to the list.
  List<QueryDocumentSnapshot<Map<String, dynamic>>> applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> complaints,
  ) {
    return complaints.where((doc) {
      final data = doc.data();
      final status = (data['status'] ?? 'open').toString().toLowerCase();

      // 1. Filter Check
      if (_filter != ComplaintFilter.all && status != _filter.name) {
        return false;
      }

      // 2. Search Check (Category, Message, or UserName)
      if (_searchQuery.isEmpty) return true;
      final category = (data['category'] ?? '').toString().toLowerCase();
      final message = (data['message'] ?? '').toString().toLowerCase();
      final userName = (data['userName'] ?? '').toString().toLowerCase();

      return category.contains(_searchQuery) ||
          message.contains(_searchQuery) ||
          userName.contains(_searchQuery);
    }).toList();
  }

  /// Marks a complaint as resolved.
  Future<ActionOutcome> resolve(String complaintId) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    try {
      await _firestore.collection('complaints').doc(complaintId).update({
        'status': 'resolved',
        'resolvedAt': FieldValue.serverTimestamp(),
      });
      return const ActionOutcome(success: true);
    } catch (e) {
      print('resolve complaint error: $e');
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}