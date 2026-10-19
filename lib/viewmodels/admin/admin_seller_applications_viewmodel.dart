// ignore_for_file: avoid_print

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Filter options for the seller applications list.
enum SellerAppFilter { all, pending, approved, rejected }

class AdminSellerApplicationsViewModel extends ChangeNotifier {
  AdminSellerApplicationsViewModel({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  bool _busy = false;
  bool get busy => _busy;

  // --- Filter & Search State ---
  SellerAppFilter _filter = SellerAppFilter.all;
  SellerAppFilter get filter => _filter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void setFilter(SellerAppFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value.trim().toLowerCase();
    notifyListeners();
  }

  /// Live stream of applications, newest first.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchApplications() {
    return _firestore
        .collection('sellerApplications')
        .orderBy('submittedAt', descending: true)
        .snapshots();
  }

  /// Applies the current filter and search query to the list.
  List<QueryDocumentSnapshot<Map<String, dynamic>>> applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> apps,
  ) {
    return apps.where((doc) {
      final data = doc.data();
      final status = (data['status'] ?? 'pending').toString().toLowerCase();

      // 1. Filter Check
      if (_filter != SellerAppFilter.all && status != _filter.name) {
        return false;
      }

      // 2. Search Check (Name or Email)
      if (_searchQuery.isEmpty) return true;
      final shopName = (data['shopName'] ?? '').toString().toLowerCase();
      final userName = (data['userName'] ?? '').toString().toLowerCase();
      final email = (data['email'] ?? '').toString().toLowerCase();

      return shopName.contains(_searchQuery) ||
          userName.contains(_searchQuery) ||
          email.contains(_searchQuery);
    }).toList();
  }

  // ------------------------------------------------------------------
  // Approve / Reject logic (unchanged)
  // ------------------------------------------------------------------
  Future<ActionOutcome> approve(Map<String, dynamic> application) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    final String uid = application['uid']?.toString() ?? '';
    if (uid.isEmpty) {
      _busy = false;
      notifyListeners();
      return const ActionOutcome(error: 'Missing seller UID');
    }

    try {
      await _firestore.collection('sellers').doc(uid).set({
        'uid': uid,
        'userName': application['userName'] ?? '',
        'email': application['email'] ?? '',
        'phone': application['phone'] ?? '',
        'shopName': application['shopName'] ?? '',
        'shopAddress': application['shopAddress'] ?? '',
        'shopDescription': application['shopDescription'] ?? '',
        'status': 'approved',
        'accountHealth': 'Excellent',
        'ratingAverage': 0.0,
        'followers': 0,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('sellerApplications').doc(uid).update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('users').doc(uid).set({
        'roles': FieldValue.arrayUnion(['seller']),
      }, SetOptions(merge: true));

      await _createNotification(
        uid: uid,
        title: 'Seller Application Approved',
        body: 'Congratulations! Your seller application has been approved. You can now start selling.',
        type: 'seller_application_approved',
      );

      return const ActionOutcome(success: true);
    } catch (e) {
      print('approve seller error: $e');
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<ActionOutcome> reject(Map<String, dynamic> application) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    final String uid = application['uid']?.toString() ?? '';
    if (uid.isEmpty) {
      _busy = false;
      notifyListeners();
      return const ActionOutcome(error: 'Missing seller UID');
    }

    try {
      await _firestore.collection('sellerApplications').doc(uid).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      await _createNotification(
        uid: uid,
        title: 'Seller Application Rejected',
        body: 'Your seller application has been rejected. Please review the details and try again.',
        type: 'seller_application_rejected',
      );

      return const ActionOutcome(success: true);
    } catch (e) {
      print('reject seller error: $e');
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _createNotification({
    required String uid,
    required String title,
    required String body,
    required String type,
  }) async {
    await _firestore
        .collection('notification')
        .doc(uid)
        .collection('items')
        .add({
          'uid': uid,
          'title': title,
          'message': body,
          'type': type,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }
}
