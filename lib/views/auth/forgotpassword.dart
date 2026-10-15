// ignore_for_file: use_build_context_synchronously

import 'package:provider/provider.dart';

import 'package:apumart/viewmodels/auth/forgot_password_viewmodel.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ForgotPasswordViewModel(AuthService()),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  bool ispressed = false;

  Future<void> _sendResetLink() async {
    final vm = context.read<ForgotPasswordViewModel>();

    if (vm.isEmailEmpty) {
      Toast.showNotification("Email can not empty!", context,);
      return;
    }

    final cancel = Toast.showLoadingToast(context);

    try {
      final outcome = await vm.sendResetLink();

      if (outcome.sent) {
        Toast.showSuccess("Please check your email!", context, Icon(Icons.done));

        cancel();

        vm.clearEmail();
      } else {
        Toast.showError(outcome.errorCode!, context, Icon(Icons.error));
      }
    } finally {
      if (mounted) {
        setState(() {
          cancel();
        });
      }
    }
  }

  void backToLogin() {
    Navigator.pop(context, const LoginPage());
  }

  void goTo(Widget page) {
    Navigator.pushAndRemoveUntil(
      context,
      CupertinoPageRoute(builder: (_) => page),
      ((route) => false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ForgotPasswordViewModel>();

    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
              child: Column(
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/logo_horizontal.png',
                        width: 200,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: Image.asset(
                        'assets/resetpassword_image.png',
                        width: 300,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Text(
                    "Forgot Password?",
                    style: TextStyle(
                      color: theme.primary,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    "No Worries! Enter your email address\nand we'll send you a link to reset\nyour password.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: vm.emailController,
                    onChanged: vm.onEmailChanged,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      errorText: vm.emailError,
                      hintText: "Email address",
                      // labelText: "Email address",
                      prefixIcon: Icon(Icons.email_outlined),
                      suffixIcon: vm.isType.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                vm.clearEmail();
                              },
                              icon: Icon(Icons.clear),
                            ),
                    ),
                  ),

                  GestureDetector(
                    onTapDown: (_) => setState(() => ispressed = true),
                    onTapUp: (_) => setState(() => ispressed = false),
                    onTapCancel: () => setState(() => ispressed = false),
                    child: AnimatedScale(
                      scale: ispressed ? 0.9 : 1,
                      duration: Duration(milliseconds: 300),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: _sendResetLink,
                            child: Text("Send Reset Link"),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextButton(onPressed: backToLogin, 
                  child: Text("Back to Login",style: TextStyle(fontSize: 15, color: theme.secondary),)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
