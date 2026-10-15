// ignore_for_file: use_build_context_synchronously

import 'dart:ui';
import 'package:apumart/services/authentication/user_change_set_password.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChangePasswordPage extends StatefulWidget {
  final Map<String, dynamic> data;

  const ChangePasswordPage({super.key, required this.data});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  bool obscureCurrent = true;
  bool obscureNew = true;

  final currentPasswordController = TextEditingController();
  
  final UserChangeSetPasswordService _changeSetPasswordService = UserChangeSetPasswordService();

  final currentuser = FirebaseAuth.instance.currentUser;


  final newPasswordController = TextEditingController();

  final confirmPasswordController = TextEditingController();

  // get user login pasword provider
  bool get hasPasswordProvider {
    final user = FirebaseAuth.instance.currentUser;

    return user?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ??
        false;
  }

  Future<void>savePassword(TextEditingController currentPasswordController,
    TextEditingController newPasswordController,
    TextEditingController confirmPasswordController
  )async{
    if(hasPasswordProvider){
      await _changeSetPasswordService.changePassword(
        currentPasswordController: currentPasswordController, 
        newPasswordController: newPasswordController,
        confirmPasswordController: confirmPasswordController,
        context: context
        );
    }else{
      await _changeSetPasswordService.setPassword(
        newPasswordController: newPasswordController,
        confirmPasswordController: confirmPasswordController,
        context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    final hasPassword = hasPasswordProvider;

    return Scaffold(
      appBar: AppBar(
        // backgroundColor: theme.surface,
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        centerTitle: true,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back_ios_new),
        ),
        title: Text(
          hasPasswordProvider ? 'Change Password' : 'Set Password',
          style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
        ),
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
          child: Container(
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                child: Column(
                  children: [
                    //change password
                    if (hasPassword) ...[
                      TextField(
                        controller: currentPasswordController,
                        obscureText: obscureCurrent,

                        decoration: InputDecoration(
                          labelText: 'Current Password',

                          prefixIcon: const Icon(Icons.lock_outline),

                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                obscureCurrent = !obscureCurrent;
                              });
                            },
                            icon: Icon(
                              obscureCurrent
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                    ],
                    ...[
                      TextField(
                        controller: newPasswordController,
                        obscureText: obscureNew,

                        decoration: InputDecoration(
                          labelText: hasPassword
                              ? 'New Password'
                              : 'Create Password',

                          prefixIcon: const Icon(Icons.lock_outline),

                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                obscureNew = !obscureNew;
                              });
                            },
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      TextField(
                        controller: confirmPasswordController,
                        obscureText: obscureNew,

                        decoration: InputDecoration(
                          labelText: 'Confirm Password',

                          prefixIcon: const Icon(Icons.lock_outline),

                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                obscureNew = !obscureNew;
                              });
                            },
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        height: 58,

                        child: CupertinoButton.tinted(
                          onPressed: (){savePassword(currentPasswordController,newPasswordController,confirmPasswordController);},

                          child: Text(
                            hasPassword ? 'Change Password' : 'Set Password',
                          ),
                        ),
                      ),
                      
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
