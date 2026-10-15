// ignore_for_file: use_build_context_synchronously

import 'package:apumart/views/admin/admin_page.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/services/notification/notification_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/buyer/user_page.dart';
import 'package:apumart/views/shared/introduction_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Noconnection extends StatefulWidget {
  final Future<bool>Function()  ontry; // ← function, not Future

  const Noconnection({super.key, required this.ontry});

  @override
  State<Noconnection> createState() => _NoconnectionState();
}

class _NoconnectionState extends State<Noconnection> {

  final NotificationService _notificationService = NotificationService();

  final AuthService _auth = AuthService();

  bool isPressed = false;
  bool isLoading = false;

  Future<void> _onTry() async {
    if (isLoading) return;

    setState(() => isLoading = true);

    try {
      // function is stored and only runs when widget.ontry();
      final hasConnection = await widget.ontry();

      if (hasConnection) {
        final prefs = await SharedPreferences.getInstance();

        final hasSeenIntro = prefs.getBool('hasSeenIntro') ?? false;

        if (!hasSeenIntro) {
          if (!mounted) return;

          Navigator.pushReplacement(
            context,
            CupertinoPageRoute(builder: (_) => const IntroductionPage()),
          );

          return;
        }

        // check firebase login
        final currentUser = FirebaseAuth.instance.currentUser;

        if (currentUser == null) {
          _goTo(const LoginPage());
        }else{
          await currentUser.reload();

          await _getUserRole(currentUser.uid);
        }
    

      } else {
        Toast.showError(
          "Please turn on your wifi or mobile data",
          context,
          const Icon(Icons.error_outline),
        );
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Retry error: $e");
      if (mounted) {
        Toast.showError(
          "Please turn on your wifi or mobile data",
          context,
          const Icon(Icons.error_outline),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _getUserRole(String uid)async{
    try{
      final snapshot = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

        if(!snapshot.exists){
          await _auth.logout();
          return;
        }
        final data = snapshot.data() as Map<String, dynamic>;
        final role = data['roles'];

        if(role is List){
          final List<String> roles = role
            .map((item)=> item.toString())
            .toList(); 

            if(roles.length == 1 && roles.first == "admin"){
              _goToHomeAndOpenNotification(const AdminPage());
              return;
            }

            if(roles.contains("buyer") && roles.contains("seller")){
               await _checkActiveRole(data);
               return;
            }

            if(roles.contains("buyer") && roles.first == "buyer"){
              _goToHomeAndOpenNotification(const UserPage());
              return;
            }
        }
        await _auth.logout();
        _goTo(const LoginPage());
    }catch(e){
        Toast.showError("Role checking error: $e", context, Icon(Icons.error));
    }
  }

  Future<void>_checkActiveRole(Map<String,dynamic> data)async{
    final activeRole = data['activeRole'];

    try{

      if(activeRole == "buyer"){
        _goToHomeAndOpenNotification(const UserPage());
        return;
      }

      if(activeRole == 'seller'){
        _goToHomeAndOpenNotification(const SellerPage());
      return;
    }

    await _auth.logout();
    _goTo(const LoginPage());

    }catch(e){
       Toast.showError("Active role checking error: $e", context, Icon(Icons.error));
    }
  }

  void _goTo(Widget page) {
    Navigator.pushReplacement(
      context,
      CupertinoPageRoute(builder: (_) => page),
    );
  }

    void _goToHomeAndOpenNotification(Widget homePage) {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      CupertinoPageRoute(
        builder: (_) => homePage,
      ),
    );

    if (_notificationService.hasPendingNotification) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notificationService.openPendingNotification();
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _onTry,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 200),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 80,
                      color: Theme.of(context).colorScheme.inversePrimary,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "No Internet Connection",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Please check your Wi-Fi or mobile data '
                      'connection and try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 30),
                    GestureDetector(
                      onTapDown: (_) => setState(() => isPressed = true),
                      onTapUp: (_) => setState(() => isPressed = false),
                      onTapCancel: () => setState(() => isPressed = false),
                      child: AnimatedScale(
                        scale: isPressed ? 0.8 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: ElevatedButton.icon(
                          onPressed: isLoading ? null : _onTry,
                          icon: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: Text(isLoading ? 'Checking...' : 'Refresh'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
