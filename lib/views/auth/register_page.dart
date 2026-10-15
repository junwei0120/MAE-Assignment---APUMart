// ignore_for_file: use_build_context_synchronously

import 'package:apumart/widgets/toast.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/auth/registerbackground.dart';
import 'package:apumart/views/auth/resendemail_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => RegisterPageState();
}

class RegisterPageState extends State<RegisterPage> {
  bool ispressed = false;
  bool ispressed2 = false;

  TextEditingController fullnameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController confirmController = TextEditingController();

  String? nameError;
  String? emailError;
  String? passwordError;
  String? confirmError;

  bool isShowPassword = true;

  final AuthService _authService = AuthService();

  // register account
  Future<void>register()async{
      final name = fullnameController.text.trim();
      final email = emailController.text.trim();
      final password = passwordController.text.trim();
      final confirmPassword = confirmController.text.trim();

      if (name.isEmpty ||
          email.isEmpty ||
          password.isEmpty) {
        Toast.showNotification("Please fill in all fields", context);
        return;
      }


      if (password != confirmPassword) {
       setState(() {
         confirmError = "Password and confirm do not match.";
       });
        return;
      }

    final cancel = Toast.showLoadingToast(context);

    try{
      
      final result = await _authService.register(
          email: email, 
          password: password, 
          userName: name
      );



      cancel();

      if(result != null){

        goTo(ResendEmailPage());
        
        Toast.showSuccess(
          'Registration successful. Please verify your email.', context,Icon(Icons.check_circle_outlined)
        );

        clearFields();
      }


    }catch(e){
      cancel();
      Toast.showError(e.toString().replaceFirst('Exception: ', ''),context,Icon(Icons.warning_amber_outlined));
    }
   
  }


  void clearFields(){
    fullnameController.clear();
    emailController.clear();
    passwordController.clear();
    confirmController.clear();
  }

  void goTo(Widget page){
    Navigator.pushAndRemoveUntil(context, CupertinoPageRoute(builder: (_)=> page),
    (((route) => false)),
    );
  }


  @override
  void initState(){
    super.initState();
  }

  @override
  void dispose(){
    super.dispose();
    emailController.dispose();
    passwordController.dispose();
    fullnameController.dispose();
    confirmController.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                        controller: fullnameController,
                        onChanged: (value) {
                          if(value.trim().isEmpty){
                            setState(() {
                              nameError = "Please enter your full name";
                            });
                          }else{
                            setState(() {
                              nameError = null;
                            });
                          }
                        },
                        keyboardType: TextInputType.name,
                        decoration: InputDecoration(
                          errorText: nameError,
                          labelText: "Full Name",
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
            
                      const SizedBox(height: 15),
            
                      // TextField
                      TextField(
                        controller: emailController,
                        onChanged: (value) {
                          if(value.trim().isEmpty){
                            setState(() {
                              emailError = "Please enter your email";
                            });
                          }else{
                            setState(() {
                              emailError = null;
                            });
                          }
                        },
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          errorText: emailError,
                          labelText: "Email Address",
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
            
                      const SizedBox(height: 15),
            
                      // TextField
                      TextField(
                        controller: passwordController,
                        onChanged: (value) {
                          if(value.trim().isEmpty){
                            setState(() {
                              passwordError = "Please enter your password";
                            });
                          }else{
                            setState(() {
                              passwordError = null;
                            });
                          }
                        },
                        obscureText: isShowPassword,
                        decoration: InputDecoration(
                          errorText: passwordError,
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
                        controller: confirmController,
                        onChanged: (value) {
                          if(value.trim().isEmpty){
                            setState(() {
                              confirmError = "Please enter your confirm password";
                            });
                          }else{
                            setState(() {
                              confirmError = null;
                            });
                          }
                        },
                        textInputAction: TextInputAction.go,
                        onSubmitted: (value) {
                          if(value.trim().isNotEmpty){
                            register();
                          }else{
                            setState(() {
                              confirmError = "Please enter your confirm password";
                            });
                          }
                        },
                        decoration: InputDecoration(
                          errorText: confirmError,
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
                                onPressed: register,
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
