// ignore_for_file: avoid_print

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';

enum UserFilter { all, buyers, sellers, admins }

class AdminUserManagementViewModel extends ChangeNotifier {
  AdminUserManagementViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  UserFilter _filter = UserFilter.all;
  UserFilter get filter => _filter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _busy = false;
  bool get busy => _busy;

  void setFilter(UserFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value.trim().toLowerCase();
    notifyListeners();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUsers() {
    return _firestore.collection('users').snapshots();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  ) {
    return users.where((doc) {
      final data = doc.data();
      final roles =
          (data['roles'] as List?)?.map((e) => e.toString()).toList() ?? [];

      switch (_filter) {
        case UserFilter.buyers:
          if (!roles.contains('buyer')) return false;
          break;
        case UserFilter.sellers:
          if (!roles.contains('seller')) return false;
          break;
        case UserFilter.admins:
          if (!roles.contains('admin')) return false;
          break;
        case UserFilter.all:
          break;
      }

      if (_searchQuery.isEmpty) return true;
      final name = (data['userName'] ?? '').toString().toLowerCase();
      final email = (data['email'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery) || email.contains(_searchQuery);
    }).toList();
  }

  // ----------------------------------------------------------
  // CREATE NEW USER
  // ----------------------------------------------------------
  Future<ActionOutcome> createUser({
    required String email,
    required String password,
    required String userName,
    required String phone,
    required List<String> roles,
  }) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: 'admin_create_user_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );



      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final credential = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? firebaseUser = credential.user;

      final bool isAdmin = roles.contains('admin');


      final newUid = credential.user!.uid;

      final normalizedRoles = roles.contains('seller') ? <String>['buyer','seller'] : roles;

      await _firestore.collection('users').doc(newUid).set({
        'uid': newUid,
        'email': email.trim(),
        'userName': userName.trim(),
        'phone': phone.trim(),
        'roles': normalizedRoles,
        'activeRole': roles.isNotEmpty ? roles.first : 'buyer',
        'address': '',
        'dateofbirth': '',
        'createAt': FieldValue.serverTimestamp(),
      });

      if(!normalizedRoles.contains('admin')){

        await firebaseUser?.sendEmailVerification();
      }

  
      await tempAuth.signOut();
      return const ActionOutcome(success: true);
    } catch (e) {
      print('createUser error: $e');
      return ActionOutcome(error: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      try {
        await tempApp?.delete();
      } catch (_) {}
      _busy = false;
      notifyListeners();
    }
  }

  // ----------------------------------------------------------
  // UPDATE (Name, Phone, and Email)
  // ----------------------------------------------------------
  /// Updates the user's Firestore document AND their Firebase Auth email
  /// (if it changed). Uses a secondary Firebase app to keep admin logged in.
  Future<ActionOutcome> updateUser({
    required String uid,
    required String userName,
    required String phone,
    required String newEmail,
    required String currentEmail, // Original email from Firestore
    String? currentPassword,     // Only required if email is being changed
  }) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    FirebaseApp? tempApp;
    try {
      final trimmedNewEmail = newEmail.trim().toLowerCase();
      final trimmedCurrentEmail = currentEmail.trim().toLowerCase();
      final emailChanged = trimmedNewEmail != trimmedCurrentEmail;

      // ---------------------------------------------------------
      // 1. If email changed, update Firebase Auth
      // ---------------------------------------------------------
      if (emailChanged) {
        if (currentPassword == null || currentPassword.isEmpty) {
          return const ActionOutcome(
            error: 'Current password is required to change the email.',
          );
        }

        // Create a temp Firebase app to avoid signing out the admin
        tempApp = await Firebase.initializeApp(
          name: 'admin_update_user_${DateTime.now().millisecondsSinceEpoch}',
          options: Firebase.app().options,
        );
        final tempAuth = FirebaseAuth.instanceFor(app: tempApp);

        // Sign in as the target user using their current credentials
        final cred = await tempAuth.signInWithEmailAndPassword(
          email: trimmedCurrentEmail,
          password: currentPassword,
        );

        // Now update their email in Firebase Auth
        await cred.user!.verifyBeforeUpdateEmail(trimmedNewEmail);

        // Sign the temp session out
        await tempAuth.signOut();
      }

      // ---------------------------------------------------------
      // 2. Update the Firestore user document
      // ---------------------------------------------------------
      await _firestore.collection('users').doc(uid).update({
        'userName': userName.trim(),
        'phone': phone.trim(),
        if (emailChanged) 'email': trimmedNewEmail,
      });

      return const ActionOutcome(success: true);
    } on FirebaseAuthException catch (e) {
      print('updateUser auth error: ${e.code} - ${e.message}');
      final msg = switch (e.code) {
        'wrong-password' || 'invalid-credential' =>
          'The current password is incorrect.',
        'email-already-in-use' =>
          'That email is already registered to another account.',
        'invalid-email' => 'The new email address is not valid.',
        'requires-recent-login' =>
          'Please ask the user to log in again before changing email.',
        'user-not-found' =>
          'The current email does not match any Firebase Auth account.',
        _ => e.message ?? 'Could not update the user.',
      };
      return ActionOutcome(error: msg);
    } catch (e) {
      print('updateUser error: $e');
      return ActionOutcome(error: e.toString());
    } finally {
      try {
        await tempApp?.delete();
      } catch (_) {}
      _busy = false;
      notifyListeners();
    }
  }

  // ----------------------------------------------------------
  // BAN / UNBAN
  // ----------------------------------------------------------
  Future<ActionOutcome> setBanned(String uid, {required bool banned}) async {
    if (_busy) return const ActionOutcome(error: 'Please wait…');
    _busy = true;
    notifyListeners();

    try {
      if (banned) {
        await _firestore.collection('users').doc(uid).update({
          'banned': true,
          'bannedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('users').doc(uid).update({
          'banned': FieldValue.delete(),
          'bannedAt': FieldValue.delete(),
        });
      }
      return const ActionOutcome(success: true);
    } catch (e) {
      return ActionOutcome(error: e.toString());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // ----------------------------------------------------------
  // DELETE
  // ----------------------------------------------------------


Future<ActionOutcome> deleteUser(String uid) async {
  if (_busy) {
    return const ActionOutcome(error: 'Please wait…');
  }

  _busy = true;
  notifyListeners();

  try {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const ActionOutcome(
        error: 'No signed-in admin. Please log in again.',
      );
    }

    final token = await currentUser.getIdToken(true);
    print('ID token available: ${token != null && token.isNotEmpty}');

    final functions = FirebaseFunctions.instanceFor(
      app: Firebase.app(),
      region: 'asia-southeast1',
    );

    final callable = functions.httpsCallable('deleteUser');

    final result = await callable.call(<String, dynamic>{
      'uid': uid,
    });

    final data = Map<String, dynamic>.from(result.data as Map);

    print('Delete result: $data');

    if (data['success'] == true) {
      return const ActionOutcome(success: true);
    }

    return ActionOutcome(
      error: data['message']?.toString() ?? 'Deletion failed.',
    );
  } on FirebaseFunctionsException catch (e) {

    return ActionOutcome(
      error: '${e.code}: ${e.message ?? 'Deletion failed.'}',
    );
  } catch (e, stackTrace) {
    print('DELETE USER ERROR: $e');
    print(stackTrace);

    return ActionOutcome(error: e.toString());
  } finally {
    _busy = false;
    notifyListeners();
  }
}


}