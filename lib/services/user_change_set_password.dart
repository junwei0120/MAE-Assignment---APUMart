// ignore_for_file: use_build_context_synchronously

import 'package:apumart/components/toast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UserChangeSetPasswordService{
  // change password
  Future<void> changePassword({
    required TextEditingController currentPasswordController,
    required TextEditingController newPasswordController,
    required TextEditingController confirmPasswordController,
    required BuildContext context,
  })async{
    final user = FirebaseAuth.instance.currentUser;

    if(user == null){
      return;
    }

    final currentPassword = currentPasswordController.text.trim();
    final newPassword = newPasswordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      Toast.showError("Please fill in all fiedls", context, Icon(Icons.error));
      return;
    }

    if (newPassword.length < 6) {
      Toast.showError("Password must be at least 6 characters", context, Icon(Icons.error));
      return;
    }

  if (newPassword != confirmPassword) {
      Toast.showError("Passwords do not match", context, Icon(Icons.error));
       return;
  }
      final cancel = Toast.showLoadingToast(context); 
  try{

    final credential = EmailAuthProvider.credential(email: user.email!, password: currentPassword);

      // verify current password
      await user.reauthenticateWithCredential(credential);

      // change password
      await user.updatePassword(newPassword);
      Toast.showSuccess("Password changed successfully", context, Icon(Icons.done));


      Navigator.pop(context);

  }on FirebaseAuthException catch(e){
    if (e.code == 'wrong-password' ||
        e.code == 'invalid-credential') {

      Toast.showError('Current password is incorrect', context, Icon(Icons.error));

    } else if (e.code == 'weak-password') {

      Toast.showError('Password is too weak', context, Icon(Icons.error));

    } else {

     Toast.showError("${e.message}", context, Icon(Icons.error));
    }
  }catch(e){
    Toast.showError("$e", context, Icon(Icons.error));
  }finally{
    cancel();
  }

  }


  // set password
  Future<void> setPassword({
      required TextEditingController newPasswordController,
      required TextEditingController confirmPasswordController,
      required BuildContext context,
    })async{
      final user = FirebaseAuth.instance.currentUser;

      if(user == null){
        return;
      }

      final newPassword = newPasswordController.text.trim();
      final confirmPassword = confirmPasswordController.text.trim();

      if (
          newPassword.isEmpty ||
          confirmPassword.isEmpty) {
        Toast.showError("Please fill in all fiedls", context, Icon(Icons.error));
        return;
      }

      if (newPassword.length < 6) {
        Toast.showError("Password must be at least 6 characters", context, Icon(Icons.error));
        return;
      }

    if (newPassword != confirmPassword) {
        Toast.showError("Passwords do not match", context, Icon(Icons.error));
        return;
    }
        final cancel = Toast.showLoadingToast(context); 
    try{
      

      final credential = EmailAuthProvider.credential(email: user.email!, password: newPassword);

        // link password to the existing Google account
        await user.linkWithCredential(credential);

        await user.sendEmailVerification();

        await user.reload();

        Toast.showSuccess("Password set successfully, Please verify your email!", context, Icon(Icons.done));


        // Navigator.pop(context);

    }on FirebaseAuthException catch(e){
     

      Toast.showError("$e", context, Icon(Icons.error));
      
    }catch(e){
      Toast.showError("$e", context, Icon(Icons.error));
    }finally{
      cancel();
    }

    }
}