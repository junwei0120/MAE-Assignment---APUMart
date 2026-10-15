// ignore_for_file: avoid_print

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:apumart/services/authentication/auth_service.dart';

/// ViewModel for the email-verification screen
/// (`views/auth/resendemail_page.dart`).
///
/// Owns the resend countdown, the periodic email-verified poll and the
/// resend/delete account actions. Toasts and navigation stay in the view.
class ResendEmailViewModel extends ChangeNotifier {
  ResendEmailViewModel(this._auth) {
    startCountDown();

    _verifyTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => checkEmailVerified(),
    );
  }

  final AuthService _auth;

  bool canResend = false;

  int countdown = 2;

  bool emailVerified = false;

  Timer? _verifyTimer;

  Timer? _countdownTimer;

  bool _disposed = false;

  /// Email of the signed-in user (empty when signed out).
  String get userEmail => _auth.currentUserEmail;

  /// Cancels the countdown timer (used before deleting the account).
  void cancelCountdown() {
    _countdownTimer?.cancel();
  }

  /// Resends the verification email.
  Future<ResendStatus> resendEmail() async {
    try {
      final sent = await _auth.resendVerificationEmail();

      if (sent) {
        canResend = false;
        notifyListeners();

        startCountDown();

        return ResendStatus.sent;
      }

      await Future.delayed(const Duration(seconds: 5));

      return ResendStatus.noUser;
    } catch (e) {
      print("can not resend $e");

      return ResendStatus.failed;
    }
  }

  /// Deletes the (unverified) account. Errors propagate, like before.
  Future<void> deleteAccount() async {
    await _auth.deleteUserAccount();
  }

  // auto check email verified
  Future<void> checkEmailVerified() async {
    try {
      final verified = await _auth.checkEmailVerified();

      if (_disposed) return;

      if (verified) {
        _verifyTimer?.cancel();
        _countdownTimer?.cancel();

        emailVerified = true;
        notifyListeners();
      }
    } catch (e) {
      print("Check email verification error: $e");
    }
  }

  // count down
  void startCountDown() {
    countdown = 60;
    canResend = false;

    _countdownTimer?.cancel();

    notifyListeners();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) return;

      if (countdown > 0) {
        countdown--;
      } else {
        canResend = true;
        timer.cancel();
      }

      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _countdownTimer?.cancel();
    _verifyTimer?.cancel();
    super.dispose();
  }
}

/// Result of [ResendEmailViewModel.resendEmail].
enum ResendStatus { sent, noUser, failed }
