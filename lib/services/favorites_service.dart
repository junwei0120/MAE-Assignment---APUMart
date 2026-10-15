import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Stores each user's saved product IDs in their Firestore profile.
class FavoritesService {
  FavoritesService._();

  static CollectionReference<Map<String, dynamic>> _favoritesForUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to manage saved items.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites');
  }

  static Stream<Set<String>> watchIds() {
    try {
      return _favoritesForUser().snapshots().map(
        (snapshot) => snapshot.docs.map((document) => document.id).toSet(),
      );
    } on StateError catch (error, stackTrace) {
      return Stream<Set<String>>.error(error, stackTrace);
    }
  }

  static Future<void> toggle(String productId, bool isSaved) async {
    final favorite = _favoritesForUser().doc(productId);
    if (isSaved) {
      await favorite.delete();
    } else {
      await favorite.set({
        'productId': productId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
