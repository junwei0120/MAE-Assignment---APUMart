// ignore_for_file: use_build_context_synchronously, non_constant_identifier_names, avoid_print

import 'dart:io';

import 'package:apumart/widgets/toast.dart';
import 'package:apumart/services/notification/notification_service.dart';
import 'package:apumart/models/user/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final NotificationService _notificationService = NotificationService();

  final googlein = GoogleSignIn.instance;

  // Register
  Future<UserModel?> register({
    required String email,
    required String password,
    required String userName,
  }) async {
    try {
      //create firebase Authentication ac
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // check user in firebase?
      final User? firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        return null;
      }

      //create UserMode object
      final UserModel usermodel = UserModel(
        uid: firebaseUser.uid,
        email: email,
        userName: userName,
        dateofbirth: '',
        phone: '',
        address: '',
        roles: ['buyer'],
        activeRole: 'buyer',
        createAt: DateTime.now(),
      );

      // save user to firestore
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(usermodel.toMap());

      // send email verification
      await firebaseUser.sendEmailVerification();


        if (!kIsWeb && Platform.isAndroid) {
          await _notificationService.getAndSaveAndroidToken();
        }

      return usermodel;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          throw Exception('Invalid email address');
        default:
          throw Exception(e.message ?? 'Registration failed');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // login
  Future<UserModel?> Login({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      // login firebase Authentication
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);

      // check user in firebase?
      final User? firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        return null;
      }

      // get user document from firestore
      final DocumentSnapshot snapshot = await _firestore
          .collection("users")
          .doc(firebaseUser.uid)
          .get();

      if (!snapshot.exists) {
        Toast.showError("User document does not exist",context,Icon(Icons.error_outline));
        return null;
      }


      final data = snapshot.data() as Map<String, dynamic>;

      final List<String> roles = List<String>.from(data['roles'] ?? []);

      final bool isAdmin = roles.contains('admin');

        if (!firebaseUser.emailVerified && !isAdmin) {
          await _auth.signOut();

          Toast.showWarning(
            "Please verify your email before logging in",
            context,
            const Icon(Icons.warning_rounded),
          );

          return null;
        }

        if (!kIsWeb && Platform.isAndroid) {
        await _notificationService.getAndSaveAndroidToken();
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('allowSessionRestore', true);
        

      // convert firestore data to UserModel get data
      final UserModel user = UserModel(
        uid: data['uid'] ?? firebaseUser.uid,
        email: data['email'] ?? firebaseUser.email,
        userName: data['userName'],
        dateofbirth: data['dateofbirth'] ?? '',
        phone: data['phone'] ?? '',
        address: data['address'] ?? '',
        roles: List<String>.from(data['roles'] ?? []),
        activeRole: data['activeRole'] ?? '',
        createAt: data['createAt'] != null
            ? (data['createAt'] as Timestamp).toDate()
            : DateTime.now(),
      );

      return user;
    } on FirebaseAuthException catch (e) {
      await FirebaseAuth.instance.signOut();

      print("Firebase Error Code: ${e.code}");
      print("Firebase Error Message: ${e.message}");

      switch (e.code) {
        case 'user-not-found':
          throw Exception("User not found.");

        case 'wrong-password':
          throw Exception("Wrong password.");

        case 'invalid-credential':
          throw Exception("Invalid email or password.");

        case 'invalid-email':
          throw Exception("Invalid email address.");

        case 'user-disabled':
          throw Exception("This account has been disabled.");

        case 'too-many-requests':
          throw Exception("Too many login attempts.");

        case 'network-request-failed':
          throw Exception("Network connection failed.");

        default:
          throw Exception(e.message ?? "Login failed.");
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // send password reset link (forgot password flow)
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // resend verification email for the signed-in user
  Future<bool> resendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    await user.sendEmailVerification();

    return true;
  }

  // reload current user and check email verified status
  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    await user.reload();

    return _auth.currentUser?.emailVerified ?? false;
  }

  // email of the signed-in user
  String get currentUserEmail => _auth.currentUser?.email ?? '';

  // logout
  Future<void> logout() async {
    try {
      // final User? firebase = _auth.currentUser;

      // if(firebase != null){
      //   // call notification instance then remove token
      // }

      await _notificationService.removeCurrentDeviceToken();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('allowSessionRestore', false);

      await _notificationService.stopListeningToNotifications();

      await _auth.signOut();
      await googlein.signOut();

    } catch (e) {
      print("Logout error $e");
    }
  }


  // delete user account
  Future<void> deleteUserAccount() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("No user logged in");
    }

    final uid = user.uid;

    try {
      
      final profileImageRef = FirebaseStorage.instance
          .ref()
          .child("ProfileImage")
          .child(uid)
          .child("profile.jpg");

       try {
        await profileImageRef.delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          rethrow;
        }
      }   


    final currentuser = FirebaseAuth.instance.currentUser;

      // user account
      await FirebaseFirestore.instance
          .collection("users")
          .doc(currentuser!.uid)
          .delete();

    final User = FirebaseAuth.instance.currentUser;

      // sellerApplication
      await FirebaseFirestore.instance
          .collection("sellerApplications")
          .doc(User!.uid)
          .delete();


      // notification inside subcollection items
      final itemsRef = FirebaseFirestore.instance
          .collection("notification")
          .doc(User.uid)
          .collection("items");

      final snapshot = await itemsRef.get();    

      final batch = FirebaseFirestore.instance.batch();

      for(final doc in snapshot.docs){
        batch.delete(doc.reference);
      }

      await batch.commit();
      
      await _notificationService.removeCurrentDeviceToken();

      await currentuser.delete();
      


    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
          "Please login again before deleting your account.",
        );
      }

      rethrow;
    }
  }
  

  // google loing
  Future<UserModel?> googlelogin({
      required BuildContext context
    })async{
    
    try{

      // get google account
      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();

      // get google authentication
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      //create firebase credentail
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      // login firebase Authentication
      final UserCredential userCredential = await _auth.signInWithCredential(credential);

      final User? firebaseUser = userCredential.user;

      if(firebaseUser == null){
       return null;
      }

      // check existing user
      final DocumentSnapshot snapshot = await _firestore
            .collection("users")
            .doc(firebaseUser.uid)
            .get();

      if(snapshot.exists){
        print("existing user");

        await _firestore
          .collection("users")
          .doc(firebaseUser.uid)
          .update({
            'createAt': DateTime.now()
          });

          // get existing user data
          final data = snapshot.data() as Map<String, dynamic>; //gets the information inside the document

          final UserModel user = UserModel(
          uid: data['uid'] ?? firebaseUser.uid,
          email: data['email'] ?? firebaseUser.email,
          userName: data['userName'],
          phone: data['phone'] ?? '',
          dateofbirth: data['dateofbirth'] ?? '',
          address: data['address'] ?? '',
          roles: List<String>.from(data['roles'] ?? []),
          activeRole: data['activeRole'] ?? '',
          createAt: data['createAt'] != null
              ? (data['createAt'] as Timestamp).toDate()
              : DateTime.now(),
        );

        return user;
      }     

      print("New google user");

      // create UserModel
      final UserModel NewUser = UserModel(
        uid: firebaseUser.uid, 
        email: firebaseUser.email ?? '', 
        userName: firebaseUser.displayName ?? '', 
        phone: firebaseUser.phoneNumber ?? '',  
        address: '', 
        dateofbirth: '', 
        roles: ['buyer'], 
        activeRole: 'buyer',
        createAt: DateTime.now(),
        );

      // first google login
      await _firestore
          .collection("users")
          .doc(firebaseUser.uid)
          .set(NewUser.toMap());

      if (!kIsWeb && Platform.isAndroid) {
        await _notificationService.getAndSaveAndroidToken();
      }

    return NewUser;
     

    }on FirebaseAuthException catch(e){
        throw Exception("Google firebase error: $e");
    }catch(e){
        throw Exception("Cancel Login");
        // print(e);
    }
  }


}
