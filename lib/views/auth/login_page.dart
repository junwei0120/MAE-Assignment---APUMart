// ignore_for_file: use_build_context_synchronously, unused_element

import 'package:provider/provider.dart';

import 'package:apumart/viewmodels/auth/login_viewmodel.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/admin/admin_page.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/models/user/user_model.dart';
import 'package:apumart/views/auth/forgotpassword.dart';
import 'package:apumart/views/auth/loginbackground.dart';
import 'package:apumart/views/auth/register_page.dart';
import 'package:apumart/views/buyer/user_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginViewModel(AuthService()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  bool ispressed = false;
  bool ispressed2 = false;

  //set bool show password
  bool isShowPassword = true;

  // login
  Future<void> _loginAccount() async {
    final vm = context.read<LoginViewModel>();

    if (vm.isInputEmpty) {
      Toast.showNotification("Please enter email and password", context);
      return;
    }

    final cancel = Toast.showLoadingToast(context);

    final outcome = await vm.login(context: context);

    cancel();

    if (outcome.message != null) {
      Toast.showWarning(
        outcome.message!,
        context,
        Icon(Icons.warning_amber_outlined),
      );
      return;
    }

    if (!mounted) return;

    final result = outcome.user;

    if (result != null) {
      if (result.roles.length == 1 && result.roles.first == "admin") {
        _goTo(AdminPage());
        return;
      } else if (result.roles.contains("buyer") &&
          result.roles.contains("seller")) {
        await _checkActiveRole(result);
        return;
        
      } else if (result.roles.contains("buyer")) {
        _goTo(UserPage());
        return;
      }
    }

    vm.clearFields();
  }

  Future<void> _checkActiveRole(UserModel result) async {
    final activeRole = result.activeRole;

    if (activeRole == "buyer") {
      _goTo(const UserPage());
      return;
    }

    if (activeRole == "seller") {
      _goTo(const SellerPage());
      return;
    }
    Toast.showToast("Check Active Role error", context);
  }

  // googleLogin
  Future<void> _googleLogin() async {
    final vm = context.read<LoginViewModel>();

    final outcome = await vm.loginWithGoogle(context: context);

    if (outcome.message != null) {
      Toast.showWarning(
        outcome.message!,
        context,
        Icon(Icons.warning_amber_outlined),
      );
      return;
    }

    final result = outcome.user;

    if (result != null) {
      if (result.roles.contains("seller") &&
          result.roles.contains("buyer")) {
        await _checkActiveRole(result);
        return;
      }

      if (result.roles.contains("buyer")) {
        _goTo(const UserPage());
        return;
      }
    }
  }

  void _goTo(Widget page) {
    Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();

    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          const LoginBackground(),
          GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 35,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 35),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(60),
                        child: Image.asset('assets/intro_icon.png', width: 170),
                      )
                    ),
                    const SizedBox(height: 30),
                    Text(
                      "Welcome back!",
                      style: TextStyle(
                        fontSize: 35,
                        fontWeight: FontWeight.bold,
                        color: theme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Sign in to continue to APU mart!",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade400,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // TextField
                    TextField(
                      controller: vm.emailController,
                      onChanged: vm.onEmailChanged,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        errorText: vm.emailError,
                        labelText: "Email Address",
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),

                    const SizedBox(height: 15),
                    
                    TextField(
                      controller: vm.passwordController,
                      obscureText: isShowPassword,
                      onChanged: vm.onPasswordChanged,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (value) {},
                      decoration: InputDecoration(
                        errorText: vm.passwordError,
                        labelText: "Password",
                        prefixIcon: Icon(Icons.password_outlined),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              isShowPassword = !isShowPassword;
                            });
                          },
                          icon: Icon(isShowPassword ? Icons.visibility : Icons.visibility_off),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),

                    //TextButton
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: (){
                            Navigator.push(context, 
                            CupertinoPageRoute(builder: (_)=>ForgotPasswordPage()));
                          },
                          child: Text("Forgot Password?"),
                        ),
                      ],
                    ),

                    //Button
                    GestureDetector(
                      onTapDown: (_) => setState(() => ispressed = true),
                      onTapUp: (_) => setState(() => ispressed = false),
                      onTapCancel: () => setState(() => ispressed = false),
                      child: AnimatedScale(
                        scale: ispressed ? 0.9 : 1,
                        duration: Duration(milliseconds: 300),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _loginAccount,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "Login",
                                    style: TextStyle(fontSize: 17),
                                  ),
                                  SizedBox(width: 12),
                                  Icon(Icons.arrow_forward),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    //Divider
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            thickness: 1,
                            color: theme.inversePrimary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "OR",
                            style: TextStyle(color: theme.secondary),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            thickness: 1,
                            color: theme.inversePrimary,
                          ),
                        ),
                      ],
                    ),

                    // Other login
                    const SizedBox(height: 10),
                    Center(
                      child: GestureDetector(
                        onTapDown: (_) => setState(() => ispressed2 = true),
                        onTapUp: (_) => setState(() => ispressed2 = false),
                        onTapCancel: () => setState(() => ispressed2 = false),

                        child: AnimatedScale(
                          scale: ispressed2 ? 0.8 : 1,
                          duration: Duration(milliseconds: 300),
                          child: InkWell(
                            focusColor: theme.primary,
                            borderRadius: BorderRadius.circular(25),
                            onTap: _googleLogin,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: theme.inversePrimary),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(15),

                                child: SizedBox(
                                  height: 50,
                                  width: 50,
                                  child: Image.asset(
                                    'assets/google_image.png',
                                    fit: BoxFit.fill,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    //Text register?
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Don't have an account?",
                          style: TextStyle(color: theme.inversePrimary),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(0),
                          child: TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                               PageRouteBuilder(
                                transitionDuration: const Duration(milliseconds: 300),
                                pageBuilder: (_, animation,_)=> const RegisterPage(),
                                transitionsBuilder: (_, animation, _, child) {
                                  final curvedAnimation = CurvedAnimation(
                                    parent: animation, 
                                    curve: Curves.easeInOut
                                    );

                                    return FadeTransition(
                                      opacity: curvedAnimation,
                                      child: ScaleTransition(
                                        scale: Tween<double>(
                                          begin: 0.98,
                                          end: 1.0,
                                        ).animate(curvedAnimation),
                                        child: child,
                                        ),
                                      ); 
                                },
                                ),
                              );
                            },
                            child: Text("Register",),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
