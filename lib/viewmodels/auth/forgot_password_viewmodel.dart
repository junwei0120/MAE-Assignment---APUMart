// ignore_for_file: avoid_print

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:apumart/services/authentication/auth_service.dart';

/// ViewModel for the forgot-password screen
/// (`views/auth/forgotpassword.dart`).
class ForgotPasswordViewModel extends ChangeNotifier {
  ForgotPasswordViewModel(this._auth);

  final AuthService _auth;

  final TextEditingController emailController = TextEditingController();

  String? emailError;
  String isType = '';

  bool get isEmailEmpty => emailController.text.trim().isEmpty;

  void onEmailChanged(String value) {
    if (value.trim().isEmpty) {
      emailError = 'Please enter your email';
    } else {
      emailError = null;
      isType = value.trim();
    }
    notifyListeners();
  }

  void clearEmail() {
    emailController.clear();
    isType = '';
    notifyListeners();
  }

  /// Sends the password reset email.
  ///
  /// Mirrors the original flow: the two known Firebase error codes are
  /// surfaced as [ResetLinkOutcome.errorCode]; any other error keeps
  /// propagating uncaught, exactly like before.
  Future<ResetLinkOutcome> sendResetLink() async {
    try {
      await _auth.sendPasswordResetEmail(email: emailController.text);

      return const ResetLinkOutcome(sent: true);
    } on FirebaseAuthException catch (e) {
      print("Firebase Error Code: ${e.code}");
      print("Firebase Error Message: ${e.message}");

      switch (e.code) {
        case 'user-not-found':
          // throw Exception("User not found.");
          return ResetLinkOutcome(sent: false, errorCode: e.code);

        case 'invalid-email':
          // throw Exception("Invalid email address.");
          return ResetLinkOutcome(sent: false, errorCode: e.code);

        default:
          throw Exception(e.message ?? "Login failed.");
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }
}

/// Result of [ForgotPasswordViewModel.sendResetLink].
class ResetLinkOutcome {
  const ResetLinkOutcome({required this.sent, this.errorCode});

  final bool sent;
  final String? errorCode;
}
