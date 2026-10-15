// ignore_for_file: use_build_context_synchronously

import 'package:provider/provider.dart';

import 'package:apumart/viewmodels/auth/register_viewmodel.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/auth/registerbackground.dart';
import 'package:apumart/views/auth/resendemail_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RegisterViewModel(AuthService()),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  bool ispressed = false;
  bool ispressed2 = false;

  bool isShowPassword = true;

  // register account
  Future<void> _register() async {
    final vm = context.read<RegisterViewModel>();

    final status = vm.validateInputs();

    if (status == RegisterStatus.missingFields) {
      Toast.showNotification("Please fill in all fields", context);
      return;
    }

    if (status == RegisterStatus.passwordMismatch) {
      return;
    }

    final cancel = Toast.showLoadingToast(context);

    final outcome = await vm.register();

    cancel();

    if (outcome.message != null) {
      Toast.showError(
        outcome.message!,
        context,
        Icon(Icons.warning_amber_outlined),
      );
      return;
    }

    if (outcome.user != null) {
      goTo(ResendEmailPage());

      Toast.showSuccess(
        'Registration successful. Please verify your email.', context,
        Icon(Icons.check_circle_outlined),
      );

      vm.clearFields();
    }
  }

  void goTo(Widget page) {
    Navigator.pushAndRemoveUntil(context, CupertinoPageRoute(builder: (_) => page),
    (((route) => false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RegisterViewModel>();

    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          const Positioned.fill(child: RegisterBackground(),),
          Positioned.fill(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                // keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 35,
                    right: 35,
                    top: 20,
                    bottom: MediaQuery.viewInsetsOf(context).bottom + 30,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 35),
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(60),
                          child: Image.asset('assets/intro_icon.png', width: 170),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        "Create Your Account!",
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: theme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Join APUMart and start your\njourney today!",
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade400,
                        ),
                      ),
            
                      const SizedBox(height: 15),
            
                      // TextField
                      TextField(
                        controller: vm.fullnameController,
                        onChanged: vm.onNameChanged,
                        keyboardType: TextInputType.name,
                        decoration: InputDecoration(
                          errorText: vm.nameError,
                          labelText: "Full Name",
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
            
                      const SizedBox(height: 15),
            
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
            
                      // TextField
                      TextField(
                        controller: vm.passwordController,
                        onChanged: vm.onPasswordChanged,
                        obscureText: isShowPassword,
                        decoration: InputDecoration(
                          errorText: vm.passwordError,
                          labelText: "Password",
                          prefixIcon: Icon(Icons.password_outlined),
                          suffixIcon: IconButton(onPressed: (){
                            setState(() {
                              isShowPassword = !isShowPassword;
                            });
                          }, icon: Icon(isShowPassword ? Icons.visibility : Icons.visibility_off)),
                        ),
                      ),
            
                      const SizedBox(height: 15),
            
                      // TextField
                      TextField(
                        obscureText: isShowPassword,
                        controller: vm.confirmController,
                        onChanged: vm.onConfirmChanged,
                        textInputAction: TextInputAction.go,
                        onSubmitted: (value) {
                          if(value.trim().isNotEmpty){
                            _register();
                          }else{
                            vm.onConfirmChanged(value);
                          }
                        },
                        decoration: InputDecoration(
                          errorText: vm.confirmError,
                          labelText: "Confirm Password",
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
                      const SizedBox(height: 20),
            
            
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
                                onPressed: _register,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "Register",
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
            
                      //Text Login?
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Already have an account?",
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
                                    pageBuilder: (_,animation,_)=> const LoginPage(),
                                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
                                            ).animate(
                                              curvedAnimation
                                              ),child: child,
                                            ),
                                          );
                                    },
                                    ),
                                );
                              },
                              child: Text("Login"),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
