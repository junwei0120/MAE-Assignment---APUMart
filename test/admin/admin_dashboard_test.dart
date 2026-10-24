import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:apumart/viewmodels/admin/admin_dashboard_viewmodel.dart';

void main() {
  group('AdminDashboardViewModel', () {
    test('initial values should be zero', () {
      // Pass the fake Firestore to avoid initializing real Firebase
      final vm = AdminDashboardViewModel(
        firestore: FakeFirebaseFirestore(),
      );

      expect(vm.totalUsers, 0);
      expect(vm.totalProducts, 0);
      expect(vm.pendingProducts, 0);
      expect(vm.pendingSellerApps, 0);
      expect(vm.statsLoading, true);
    });

    test('loadStats() should complete without error', () async {
      final fakeFirestore = FakeFirebaseFirestore();

      // Seed some fake data
      await fakeFirestore.collection('users').add({'userName': 'Test'});
      await fakeFirestore.collection('products').add({'status': 'pending'});
      await fakeFirestore
          .collection('sellerApplications')
          .add({'status': 'pending'});

      final vm = AdminDashboardViewModel(firestore: fakeFirestore);
      await vm.loadStats();

      expect(vm.statsLoading, false);
      expect(vm.totalUsers, 1);
      expect(vm.totalProducts, 1);
      expect(vm.pendingProducts, 1);
      expect(vm.pendingSellerApps, 1);
    });
  });
}