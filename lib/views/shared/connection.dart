// ignore_for_file: unnecessary_underscores, use_build_context_synchronously

import 'package:apumart/views/admin/admin_page.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/services/notification/notification_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/buyer/user_page.dart';
import 'package:apumart/views/shared/introduction_page.dart';
import 'package:apumart/views/shared/noconnection.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConnectionCheckScreen extends StatefulWidget {
  const ConnectionCheckScreen({super.key});

  @override
  State<ConnectionCheckScreen> createState() => _ConnectionCheckScreenState();
}

class _ConnectionCheckScreenState extends State<ConnectionCheckScreen> {
  final AuthService _auth = AuthService();

  final _firestore = FirebaseFirestore.instance;

  final NotificationService _notificationService = NotificationService();

  bool checking = true;

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  // return true if internet is connected.
  Future<bool> _hasInternet() async {
    final result = await Connectivity().checkConnectivity();
    return result.any((result) => result != ConnectivityResult.none);
  }

  Future<void> _checkConnection() async {
    try {
      // Small delay so the splash/checking screen doesn't disappear too fast
      //  await Future.delayed(const Duration(milliseconds: 700));

      if (!mounted) return;

      final hasConnection = await _hasInternet();

      setState(() {
        checking = false;
      });

      if (hasConnection) {
        final prefs = await SharedPreferences.getInstance();

        // the user has not seen the intro yet so is false.
        final hasSeenIntro = prefs.getBool('hasSeenIntro') ?? false;

        // !false = true, New user
        if (!hasSeenIntro) {
          if (!mounted) return;

          _goTo(IntroductionPage());

          return;
        }

        // check firebase login
        final currentUser = FirebaseAuth.instance.currentUser;

        if (currentUser == null) {
          _goTo(const LoginPage());
          return;
        } else {
          await currentUser.reload();

          await _getUserRole(currentUser.uid);
        }
      } else {
        // No connection, pass a function(reference) that only check connectivity
        _goTo(Noconnection(ontry: _hasInternet));
        Toast.showError(
          "Please turn on your wifi or mobile data",
          context,
          Icon(Icons.error_outline),
        );
        return;
      }
    } catch (e) {
      debugPrint("Connection error: $e");

      if (!mounted) return;

      _goTo(const ConnectionCheckScreen());
    }
  }

  //check user role is admin or user
  Future<void> _getUserRole(String uid) async {
    try {
      final snapshot = await _firestore.collection("users").doc(uid).get();

      if (!snapshot.exists) {
        await _auth.logout();
        _goTo(const LoginPage());
        return;
      }
      final data = snapshot.data() as Map<String, dynamic>;

      final role = data['roles'];

      if (role is List) {
        final List<String> roles = role.map((item) => item.toString()).toList();

        if (roles.length == 1 && roles.first == "admin") {
          _goToHomeAndOpenNotification(const AdminPage());
          return;
        }

        if (roles.contains("buyer") && roles.contains("seller")) {
          await _checkActiveRole(data);
          return;
        } else {
          if (roles.contains("buyer") && roles.first == "buyer") {
            _goToHomeAndOpenNotification(const UserPage());
            return;
          }
        }
      }
      await _auth.logout();
      _goTo(const LoginPage());
    } catch (e) {
      Toast.showError("Role checking error: $e", context, Icon(Icons.error));
    }
  }

  Future<void> _checkActiveRole(Map<String, dynamic> data) async {
    final activeRole = data['activeRole'];

    if (activeRole == 'buyer') {
      _goToHomeAndOpenNotification(const UserPage());
      return;
    }

    if (activeRole == 'seller') {
      _goToHomeAndOpenNotification(const SellerPage());
      return;
    }

    await _auth.logout();
    _goTo(const LoginPage());
  }

  void _goTo(Widget page) {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      CupertinoPageRoute(builder: (_) => page),
    );
  }

  void _goToHomeAndOpenNotification(Widget homePage) {
    if (!mounted) return;

    final hasPending = _notificationService.hasPendingNotification;

    debugPrint('Pending notification: $hasPending');

    Navigator.pushReplacement(
      context,
      CupertinoPageRoute(builder: (_) => homePage),
    );

    if (hasPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notificationService.openPendingNotification();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.inversePrimary,
        ),
      ),
    );
  }
}
