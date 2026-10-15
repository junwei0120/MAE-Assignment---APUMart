import 'package:flutter/material.dart';

import 'package:apumart/models/user/user_model.dart';
import 'package:apumart/services/authentication/auth_service.dart';

/// ViewModel for the login screen (`views/auth/login_page.dart`).
///
/// Owns the form state (controllers, validation errors) and the login
/// actions. The view stays declarative: it renders this state, forwards
/// events, and keeps all toasts + navigation on its side.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel(this._auth);

  final AuthService _auth;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  String? emailError;
  String? passwordError;

  bool get isInputEmpty =>
      emailController.text.trim().isEmpty ||
      passwordController.text.trim().isEmpty;

  void onEmailChanged(String value) {
    emailError = value.trim().isEmpty ? 'Please enter your email' : null;
    notifyListeners();
  }

  void onPasswordChanged(String value) {
    passwordError = value.trim().isEmpty ? 'Please enter your password' : null;
    notifyListeners();
  }

  /// Email + password login.
  ///
  /// NOTE: [context] is only forwarded to [AuthService] because the service
  /// still shows toasts internally (legacy behavior). When the service is
  /// refactored to surface results instead of toasting, this parameter can
  /// be removed.
  Future<LoginOutcome> login({required BuildContext context}) async {
    try {
      final result = await _auth.Login(
        context: context,
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      return LoginOutcome(user: result);
    } catch (e) {
      debugPrint('$e.');

      return LoginOutcome(message: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Google sign-in flow.
  Future<LoginOutcome> loginWithGoogle({required BuildContext context}) async {
    try {
      final result = await _auth.googlelogin(context: context);

      return LoginOutcome(user: result);
    } catch (e) {
      return LoginOutcome(message: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void clearFields() {
    emailController.clear();
    passwordController.clear();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}

/// Result of a login attempt.
///
/// [user] is non-null when the account was resolved; [message] is non-null
/// when the attempt failed and the view should surface the error.
class LoginOutcome {
  const LoginOutcome({this.user, this.message});

  final UserModel? user;
  final String? message;
}
