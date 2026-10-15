// ignore_for_file: use_build_context_synchronously, unused_element

import 'package:apumart/views/admin/admin_page.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/models/user/user_model.dart';
import 'package:apumart/views/auth/forgotpassword.dart';
import 'package:apumart/views/auth/loginbackground.dart';
import 'package:apumart/views/auth/register_page.dart';
import 'package:apumart/views/buyer/user_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  bool ispressed = false;
  bool ispressed2 = false;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  //check email password error
  String? emailError;
  String? passworError;

  //set bool show password
  bool isShowPassword = true;


  // call Auth class service
  final AuthService _auth = AuthService();

  // login
  Future<void> loginAccount()async{
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if(email.isEmpty || password.isEmpty){
      Toast.showNotification("Please enter email and password", context);
      return;
    }

    final cancel = Toast.showLoadingToast(context);

    try{
     
      final result = await _auth.Login(
          context: context,
          email: email, 
          password: password
        );      
      

        cancel();

      if(!mounted)return;

        if(result != null){
          if(result.roles.length == 1 && result.roles.first == "admin"){

            _goTo(AdminPage());
            return;

          }else if(result.roles.contains("buyer") && result.roles.contains("seller")){

            await _checkActiveRole(result);
            

          }else if(result.roles.contains("buyer")){
            _goTo(UserPage());
            return;
          }
          
        }
        clearfield();
 
      
    }catch(e){
      cancel();
       debugPrint(
      '$e.',
    );
      Toast.showWarning(e.toString().replaceFirst('Exception: ', ''),context,Icon(Icons.warning_amber_outlined));
    }

  }

  Future<void>_checkActiveRole(UserModel result)async{
    final activeRole = result.activeRole;

    if(activeRole == "buyer"){
      _goTo(const UserPage());
      return;
    }

    if(activeRole == "seller"){
      _goTo(const SellerPage());
      return;
    }
     Toast.showToast("Check Active Role error", context);
  }

  // googleLogin
  Future<void>googleLogin()async{

    try{
        final result = await _auth.googlelogin(context: context);

        if(result != null){
          if(result.roles.contains("seller") && result.roles.contains("buyer")){

            await _checkActiveRole(result);
           return;
           
          }
          
          if(result.roles.contains("buyer")){
             _goTo(const UserPage());
             return;
          }
        }
    }catch(e){
        Toast.showWarning(e.toString().replaceFirst('Exception: ', ''),context,Icon(Icons.warning_amber_outlined));
    }
  }
  
  void _goTo(Widget page){
    Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => page));
  }

  void clearfield(){
    emailController.clear();
    passwordController.clear();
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
  }

  @override
  Widget build(BuildContext context) {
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
                    
                    TextField(
                      controller: passwordController,
                      obscureText: isShowPassword,
                      onChanged: (value) {
                        if(value.trim().isEmpty){
                          setState(() {
                            passworError = "Please enter your password";
                          });
                        }else{
                          setState(() {
                            passworError = null;
                          });
                        }
                      },
                      textInputAction: TextInputAction.go,
                      onSubmitted: (value) {},
                      decoration: InputDecoration(
                        errorText: passworError,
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
                              onPressed: loginAccount,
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
                            onTap: googleLogin,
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
