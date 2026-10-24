// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:apumart/viewmodels/admin/admin_user_management_viewmodel.dart';

void main() {

  group('AdminUserManagementViewModel', () {
    late FakeFirebaseFirestore fakeFirestore;
    late AdminUserManagementViewModel vm;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      vm = AdminUserManagementViewModel(firestore: fakeFirestore);
    });

    // ---------------------------------------------------------
    // TEST 1: Initial state
    // ---------------------------------------------------------
    test('initial state is correct', () {
      expect(vm.filter, UserFilter.all);
      expect(vm.searchQuery, '');
      expect(vm.busy, false);
    });

    // ---------------------------------------------------------
    // TEST 2: Filter state changes
    // ---------------------------------------------------------
    test('setFilter updates the filter', () {
      vm.setFilter(UserFilter.sellers);
      expect(vm.filter, UserFilter.sellers);

      vm.setFilter(UserFilter.admins);
      expect(vm.filter, UserFilter.admins);
    });

    // ---------------------------------------------------------
    // TEST 3: Search query updates
    // ---------------------------------------------------------
    test('setSearchQuery updates the search query', () {
      vm.setSearchQuery('  John  ');
      expect(vm.searchQuery, 'john');
    });

    // ---------------------------------------------------------
    // TEST 4: applyFilters — Role filtering
    // ---------------------------------------------------------
    test('applyFilters filters by role correctly', () async {
      await fakeFirestore.collection('users').add({
        'userName': 'Alice',
        'email': 'alice@test.com',
        'roles': ['buyer'],
      });
      await fakeFirestore.collection('users').add({
        'userName': 'Bob',
        'email': 'bob@test.com',
        'roles': ['buyer', 'seller'],
      });
      await fakeFirestore.collection('users').add({
        'userName': 'Charlie',
        'email': 'charlie@test.com',
        'roles': ['admin'],
      });

      final snapshot = await fakeFirestore.collection('users').get();

      vm.setFilter(UserFilter.buyers);
      expect(vm.applyFilters(snapshot.docs).length, 2);

      vm.setFilter(UserFilter.sellers);
      expect(vm.applyFilters(snapshot.docs).length, 1);

      vm.setFilter(UserFilter.admins);
      expect(vm.applyFilters(snapshot.docs).length, 1);

      vm.setFilter(UserFilter.all);
      expect(vm.applyFilters(snapshot.docs).length, 3);
    });

    // ---------------------------------------------------------
    // TEST 5: applyFilters — Search
    // ---------------------------------------------------------
    test('applyFilters filters by search query', () async {
      await fakeFirestore.collection('users').add({
        'userName': 'John Doe',
        'email': 'john@test.com',
        'roles': ['buyer'],
      });
      await fakeFirestore.collection('users').add({
        'userName': 'Jane Smith',
        'email': 'jane@test.com',
        'roles': ['buyer'],
      });

      final snapshot = await fakeFirestore.collection('users').get();

      vm.setSearchQuery('john');
      expect(vm.applyFilters(snapshot.docs).length, 1);

      vm.setSearchQuery('jane');
      expect(vm.applyFilters(snapshot.docs).length, 1);

      vm.setSearchQuery('mike');
      expect(vm.applyFilters(snapshot.docs).length, 0);
    });

    // ---------------------------------------------------------
    // TEST 6: setBanned — Ban a user
    // ---------------------------------------------------------
    test('setBanned bans a user', () async {
      final docRef = await fakeFirestore.collection('users').add({
        'userName': 'Alice',
      });

      final outcome = await vm.setBanned(docRef.id, banned: true);
      expect(outcome.ok, true);

      final updatedDoc = await docRef.get();
      expect(updatedDoc.data()!['banned'], true);
      expect(updatedDoc.data()!['bannedAt'], isNotNull);
    });

    // ---------------------------------------------------------
    // TEST 7: setBanned — Un-ban a user
    // ---------------------------------------------------------
    test('setBanned un-bans a user', () async {
      final docRef = await fakeFirestore.collection('users').add({
        'userName': 'Alice',
        'banned': true,
      });

      final outcome = await vm.setBanned(docRef.id, banned: false);
      expect(outcome.ok, true);

      final updatedDoc = await docRef.get();
      expect(updatedDoc.data()!['banned'], isNull);
    });

    // ---------------------------------------------------------
    // TEST 8: updateUser — Update name and phone
    // ---------------------------------------------------------
    test('updateUser updates name and phone', () async {
      final docRef = await fakeFirestore.collection('users').add({
        'userName': 'Old Name',
        'phone': '000',
        'email': 'test@test.com',
      });

      final outcome = await vm.updateUser(
        uid: docRef.id,
        userName: 'New Name',
        phone: '123-456',
        newEmail: 'test@test.com',
        currentEmail: 'test@test.com',
      );

      expect(outcome.ok, true);

      final updatedDoc = await docRef.get();
      expect(updatedDoc.data()!['userName'], 'New Name');
      expect(updatedDoc.data()!['phone'], '123-456');
    });

    // ---------------------------------------------------------
    // TEST 10: updateUser — Missing password for email change
    // ---------------------------------------------------------
    test('updateUser fails when email changes without password', () async {
      final docRef = await fakeFirestore.collection('users').add({
        'userName': 'Alice',
        'email': 'old@test.com',
      });

      final outcome = await vm.updateUser(
        uid: docRef.id,
        userName: 'Alice',
        phone: '',
        newEmail: 'new@test.com',
        currentEmail: 'old@test.com',
        currentPassword: null,
      );

      expect(outcome.ok, false);
      expect(outcome.error, contains('password'));
    });
  });
}
