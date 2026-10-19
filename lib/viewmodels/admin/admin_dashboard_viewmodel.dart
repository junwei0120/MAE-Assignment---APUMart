// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AdminDashboardViewModel extends ChangeNotifier {
  AdminDashboardViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  // --- Stats ---
  int totalUsers = 0;
  int totalProducts = 0;
  int pendingProducts = 0;
  int pendingSellerApps = 0;

  bool _statsLoading = true;
  bool get statsLoading => _statsLoading;

  String? _statsError;
  String? get statsError => _statsError;

  Future<void> loadStats() async {
    _statsLoading = true;
    _statsError = null;
    notifyListeners();

    try {
      // Use efficient Count Aggregate queries instead of downloading
      // every document. This saves Firestore reads and is much faster.
      final results = await Future.wait([
        _firestore.collection('users').count().get(),
        _firestore.collection('products').count().get(),
        _firestore
            .collection('products')
            .where('status', isEqualTo: 'pending')
            .count()
            .get(),
        _firestore
            .collection('sellerApplications')
            .where('status', isEqualTo: 'pending')
            .count()
            .get(),
      ]);

      totalUsers = results[0].count ?? 0;
      totalProducts = results[1].count ?? 0;
      pendingProducts = results[2].count ?? 0;
      pendingSellerApps = results[3].count ?? 0;
      
    } catch (e) {
      _statsError = e.toString();
      print('AdminDashboard.loadStats error: $e');
    } finally {
      _statsLoading = false;
      notifyListeners();
    }
  }
}