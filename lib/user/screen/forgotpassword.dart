// ignore_for_file: avoid_print, use_build_context_synchronously

import 'package:apumart/components/toast.dart';
import 'package:apumart/user/screen/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController emailController = TextEditingController();

  String? emailError;

  String isType = '';

  bool ispressed = false;

  Future<void>sendResetLink()async{
    
    if(emailController.text.trim().isEmpty){
      Toast.showNotification("Email can not empty!",context,);
    }else{

        final cancel = Toast.showLoadingToast(context);

      try{
        await FirebaseAuth.instance.sendPasswordResetEmail(email: emailController.text);
        
        Toast.showSuccess("Please check your email!",context,Icon(Icons.done));

        cancel();

        setState(() {
          emailController.clear();
          isType = '';
        });

      }on FirebaseAuthException catch(e){
        print("Firebase Error Code: ${e.code}");
        print("Firebase Error Message: ${e.message}");
        

        switch (e.code) {
          case 'user-not-found':
            // throw Exception("User not found.");
             Toast.showError(e.code, context, Icon(Icons.error));


          case 'invalid-email':
            // throw Exception("Invalid email address.");
              Toast.showError(e.code, context, Icon(Icons.error));

          default:
             throw Exception(e.message ?? "Login failed.");           
        }
      }finally{
        if(mounted){
          setState(() {
            cancel();
          });
        }
      }
    }


  }
  
  void backToLogin(){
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
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    controller: emailController,
                    onChanged: (value) {
                      if (value.trim().isEmpty) {
                        setState(() {
                          emailError = "Please enter your email";
                        });
                      } else {
                        setState(() {
                          emailError = null;
                          isType = value.trim();
                        });
                      }
                    },
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      errorText: emailError,
                      hintText: "Email address",
                      // labelText: "Email address",
                      prefixIcon: Icon(Icons.email_outlined),
                      suffixIcon: isType.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                emailController.clear();
                                setState(() {
                                  isType = '';
                                });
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
                            onPressed: sendResetLink,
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
