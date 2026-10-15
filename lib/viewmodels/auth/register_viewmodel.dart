import 'package:flutter/material.dart';

import 'package:apumart/models/user/user_model.dart';
import 'package:apumart/services/authentication/auth_service.dart';

/// ViewModel for the register screen (`views/auth/register_page.dart`).
///
/// Owns the four text controllers, field validation state and the account
/// registration action. Toasts and navigation stay in the view.
class RegisterViewModel extends ChangeNotifier {
  RegisterViewModel(this._authService);

  final AuthService _authService;

  final TextEditingController fullnameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();

  String? nameError;
  String? emailError;
  String? passwordError;
  String? confirmError;

  void onNameChanged(String value) {
    nameError = value.trim().isEmpty ? 'Please enter your full name' : null;
    notifyListeners();
  }

  void onEmailChanged(String value) {
    emailError = value.trim().isEmpty ? 'Please enter your email' : null;
    notifyListeners();
  }

  void onPasswordChanged(String value) {
    passwordError = value.trim().isEmpty ? 'Please enter your password' : null;
    notifyListeners();
  }

  void onConfirmChanged(String value) {
    confirmError =
        value.trim().isEmpty ? 'Please enter your confirm password' : null;
    notifyListeners();
  }

  /// Pre-flight validation, mirroring the original submit flow:
  /// empty fields first, then password/confirm match.
  ///
  /// Returns `null` when the form is ready to submit.
  RegisterStatus? validateInputs() {
    final name = fullnameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      return RegisterStatus.missingFields;
    }

    if (password != confirmPassword) {
      confirmError = 'Password and confirm do not match.';
      notifyListeners();
      return RegisterStatus.passwordMismatch;
    }

    return null;
  }

  /// Creates the account via [AuthService]. Call [validateInputs] first.
  Future<RegisterOutcome> register() async {
    try {
      final result = await _authService.register(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        userName: fullnameController.text.trim(),
      );

      return RegisterOutcome(user: result);
    } catch (e) {
      return RegisterOutcome(
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void clearFields() {
    fullnameController.clear();
    emailController.clear();
    passwordController.clear();
    confirmController.clear();
  }

  @override
  void dispose() {
    fullnameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }
}

/// Result of [RegisterViewModel.validateInputs].
enum RegisterStatus { missingFields, passwordMismatch }

/// Result of a registration attempt.
class RegisterOutcome {
  const RegisterOutcome({this.user, this.message});

  final UserModel? user;
  final String? message;
}
