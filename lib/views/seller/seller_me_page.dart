
import 'package:apumart/views/seller/seller_about_page.dart';
import 'package:apumart/views/seller/seller_account_security_page.dart';
import 'package:apumart/views/seller/seller_display_page.dart';
import 'package:apumart/views/seller/seller_feedback_page.dart';
import 'package:apumart/views/seller/seller_local_notification.dart';
import 'package:apumart/views/seller/seller_shop_page.dart';
import 'package:apumart/views/seller/seller_system_setting_page.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/buyer/user_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SMePage extends StatefulWidget {
  const SMePage({super.key});

  @override
  State<SMePage> createState() => _SMePageState();
}

class _SMePageState extends State<SMePage> {

  final AuthService _auth  = AuthService();

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

  final itemss = [
    {
      'icon': Icons.person_outline,
      'title': 'Account & Security',
      'pages': const SellerAccountSecurityPage(),
    },
    {
      'icon': Icons.settings,
      'title': 'System Settings',
      'pages': const SellerSystemSettingPage(),
    },
    {
      'icon': Icons.dark_mode_outlined,
      'title': 'Display',
      'pages': const SellerDisplayPage(),
    },
    {
      'icon': Icons.notifications_outlined,
      'title': 'Notifications',
      'pages': const SellerLocalNotification(),
    },
    {
      'icon': Icons.info_outline,
      'title': 'About',
      'pages': const SellerAboutPage(),
    },
  ];

  void goTo(Map<String, Object> data) {
    final page = data['pages'];
    Navigator.push(context, CupertinoPageRoute(builder: (_) => page as Widget));
  }

  void go(Widget page) {

    Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
  }

  Future<void> goBuyer() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    try {
      Navigator.pushReplacement(
        context,
        CupertinoPageRoute(builder: (_) => UserPage()),
      );

      await _firestore.collection("users").doc(user.uid).update({
        'activeRole': 'buyer',
      });
    } catch (e) {
      debugPrint("update error activeRole: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 100),
          child: Column(
            children: [
              // first container------------------------------------------------------
              Container(
                decoration: BoxDecoration(color: theme.onPrimary),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.push(context, CupertinoPageRoute(builder: (_)=> SellerShopPage(sellerId: user!.uid,)));
                            },
                            label: Text("View Shop"),
                            icon: Icon(Icons.shop_outlined),
                          ),
                        ),

                        SizedBox(
                          height: 30,
                          child: VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: Colors.grey,
                          ),
                        ),

                        Expanded(
                          child: TextButton.icon(
                            onPressed: () {
                              goBuyer();
                            },
                            label: Text("Go Buyer"),
                            icon: Icon(Icons.business_center_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // second container------------------------------------------------
              Container(
                decoration: BoxDecoration(
                  color: theme.onPrimary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withValues(alpha: 0.12),
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Performance Data",
                          style: TextStyle(
                            color: theme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 25),

                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.primaryFixed,
                                  border: Border.all(
                                    color: theme.inversePrimary,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 10,
                                    left: 10,
                                  ),
                                  child: SizedBox(
                                    height: 80,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Account Health",
                                          style: TextStyle(
                                            color: theme.onSurfaceVariant,
                                            fontWeight: FontWeight.w400,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          "Excellecent",
                                          style: TextStyle(
                                            color: theme.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.onPrimary,
                                  border: Border.all(
                                    color: theme.inversePrimary,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 10,
                                    left: 10,
                                  ),
                                  child: SizedBox(
                                    height: 80,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Shop Rating",
                                          style: TextStyle(
                                            color: theme.onSurfaceVariant,
                                            fontWeight: FontWeight.w400,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          "5.0",
                                          style: TextStyle(
                                            color: theme.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // third container
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.onPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withValues(alpha: 0.12),
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Contact & Feedback",
                            style: TextStyle(
                              color: theme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 15),

                          Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              splashColor: Colors.black.withValues(alpha: 0.08),
                              highlightColor: Colors.black.withValues(
                                alpha: 0.06,
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  CupertinoPageRoute(
                                    builder: (_) => SellerFeedbackPage(),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.feedback_outlined,
                                      color: theme.secondary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        "Feedback",
                                        style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_ios_outlined,
                                      color: theme.secondary,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // fourth container
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.onPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withValues(alpha: 0.12),
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Settings",
                            style: TextStyle(
                              color: theme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 15),

                          Column(
                            children: List.generate(itemss.length, (index) {
                              final data = itemss[index];

                              return Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  splashColor: Colors.black.withValues(
                                    alpha: 0.08,
                                  ),
                                  highlightColor: Colors.black.withValues(
                                    alpha: 0.06,
                                  ),
                                  onTap: () {
                                    goTo(data);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Icon(
                                          data['icon'] as IconData,
                                          color: theme.secondary,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            data['title'] as String,
                                            textAlign: TextAlign.start,
                                            style: TextStyle(
                                              color: theme.primary,
                                              fontWeight: FontWeight.w400,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),

                                        Icon(
                                          Icons.arrow_forward_ios_outlined,
                                          color: theme.secondary,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // fifth container button--------------------------------------------------------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: CupertinoButton.tinted(
                  child: SizedBox(
                    width: double.infinity,
                    child: Text("Logout", textAlign: TextAlign.center),
                  ),
                  onPressed: () async {
                    await _auth.logout();

                    if (!context.mounted) return;

                    Navigator.pushReplacement(
                      context,
                      CupertinoPageRoute(
                        builder: (_) => const LoginPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
