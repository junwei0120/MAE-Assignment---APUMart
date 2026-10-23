// ignore_for_file: use_build_context_synchronously, avoid_unnecessary_containers

import 'package:animations/animations.dart';
import 'package:apumart/views/seller/seller_application_page.dart';
import 'package:apumart/views/seller/seller_page.dart';
import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/buyer/user_my_reviews_page.dart';
import 'package:apumart/views/buyer/user_order_page.dart';
import 'package:apumart/views/buyer/user_profile2_page.dart';
import 'package:apumart/views/buyer/user_setting_page.dart';
import 'package:apumart/views/buyer/user_to_rate_page.dart';
import 'package:apumart/views/buyer/user_customer_support_page.dart';
import 'package:apumart/widgets/fullscreen_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class UProfilePage extends StatefulWidget {
  const UProfilePage({super.key});

  @override
  State<UProfilePage> createState() => _UProfilePageState();
}

class _UProfilePageState extends State<UProfilePage> {
  final AuthService _auth = AuthService();

  final User? user = FirebaseAuth.instance.currentUser;

  final _firestore = FirebaseFirestore.instance;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userDocumentStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>>
  _sellerApplicationStream;

  final items = [
    {
      'icon': Icons.shopping_bag_outlined,
      'title': 'My Orders',
      'page': const UOrderPage(),
    },
    {
      'icon': Icons.payment_outlined,
      'title': 'To Pay',
      'page': const UOrderPage(filter: BuyerOrderFilter.toPay),
    },
    {
      'icon': Icons.local_shipping_outlined,
      'title': 'To Ship',
      'page': const UOrderPage(filter: BuyerOrderFilter.toShip),
    },
    {
      'icon': Icons.done_outline,
      'title': 'Completed',
      'page': const UOrderPage(filter: BuyerOrderFilter.completed),
    },
  ];

  final items2 = [
    {
      'icon': Icons.assignment_outlined,
      'title': 'To Rate',
      'iconarrow': Icons.arrow_forward_ios,
      'page': const UToRatePage(),
    },
    {
      'icon': Icons.star_border_outlined,
      'title': 'My Review',
      'iconarrow': Icons.arrow_forward_ios,
      'page': const UMyReviewsPage(),
    },
    {
      'icon': Icons.headset_mic_outlined,
      'title': 'Customer Support',
      'iconarrow': Icons.arrow_forward_ios,
      'page': const UCustomerSupportPage(),
    },
    {
      'icon': Icons.settings,
      'title': 'Settings',
      'iconarrow': Icons.arrow_forward_ios,
      'page': const UserSettingPage(),
    },
  ];

  // handle seller register
  Future<void> handleSellNow(String status, Map<String, dynamic> data) async {
    switch (status) {
      case 'none':
        // Go to seller application page
        Navigator.push(
          context,
          CupertinoPageRoute(builder: (_) => SellerApplicationPage(data: data)),
        );
        break;

      case 'pending':
        break;

      case 'rejected':
        // Go to seller application page again
        Navigator.push(
          context,
          CupertinoPageRoute(builder: (_) => SellerApplicationPage(data: data)),
        );
        break;

      case 'approved':
        // Go directly to seller page
        await _firestore.collection("users").doc(user!.uid).update({
          'activeRole': 'seller',
        });

        Navigator.pushReplacement(
          context,
          CupertinoPageRoute(builder: (_) => SellerPage()),
        );
        break;
    }
  }

  // get user approved or not

  void goTo(Map<String, Object> item) {
    final page = item['page'];
    if (item['title'] == 'To Rate') {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page as Widget),
      );
      return;
    }

    Navigator.push(context, CupertinoPageRoute(builder: (_) => page as Widget));
  }

  void goToPage(Widget page) {
    Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
  }

  @override
  void initState() {
    super.initState();

    //init one user document
    _userDocumentStream = _firestore
        .collection("users")
        .doc(user!.uid)
        .snapshots();

    //init all user document
    _sellerApplicationStream = _firestore
        .collection("sellerApplications")
        .where('uid', isEqualTo: user!.uid)
        .limit(1)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    // final screenWidth = MediaQuery.of(context).size.width;
    // final itemWidth = (screenWidth - 16 * 2 - 4 * 8) / 4;

    return Scaffold(
      body: StreamBuilder(
        stream: _userDocumentStream,

        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (userSnapshot.hasError) {
            return Center(child: Text("${userSnapshot.error}"));
          }

          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text("User not found"));
          }

          final data = userSnapshot.data?.data() ?? {};

          final profileImage = data['profileImage'];

          final hasProfileImage =
              profileImage != null && profileImage['url'] != null;

          final String? profileImageUrl = profileImage is Map<String, dynamic>
              ? profileImage['url'] as String?
              : null;

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(
                top: 12,
                left: 12,
                right: 12,
                bottom: 100,
              ),
              child: Column(
                children: [
                  // first hear piuter and name------------------------------------------------------------
                  OpenContainer(
                    transitionDuration: const Duration(milliseconds: 500),
                    closedShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    openShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                    openColor: theme.onPrimary,
                    closedColor: theme.onPrimary,
                    closedBuilder: (context, openContainer) {
                      final theme = Theme.of(context).colorScheme;

                      return Container(
                        decoration: BoxDecoration(
                          color: theme.onPrimary,
                          borderRadius: BorderRadius.circular(20),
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
                            horizontal: 15,
                            vertical: 12,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 88,
                            child: Row(
                              children: [
                                Container(
                                  width: 65,
                                  height: 65,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: theme.inversePrimary,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadiusGeometry.circular(
                                      50,
                                    ),
                                    child: hasProfileImage
                                        ? Hero(
                                            tag: profileImageUrl!,
                                            flightShuttleBuilder:
                                                (
                                                  flightContext,
                                                  animation,
                                                  flightDirection,
                                                  fromHeroContext,
                                                  toHeroContext,
                                                ) {
                                                  return AnimatedBuilder(
                                                    animation: animation,
                                                    builder: (context, child) {
                                                      final radius =
                                                          Tween<double>(
                                                            begin: 80,
                                                            end: 0,
                                                          ).evaluate(animation);

                                                      return ClipRRect(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              radius,
                                                            ),
                                                        child: child,
                                                      );
                                                    },
                                                    child: CachedNetworkImage(
                                                      memCacheHeight: 450,
                                                      memCacheWidth: 450,
                                                      imageUrl: profileImageUrl,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  );
                                                },
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  CupertinoPageRoute(
                                                    builder: (_) =>
                                                        FullScreenView(
                                                          imagePath: [
                                                            profileImageUrl,
                                                          ],
                                                          initialIndex: 0,
                                                        ),
                                                  ),
                                                );
                                              },
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(50),
                                                child: CachedNetworkImage(
                                                  memCacheHeight: 450,
                                                  memCacheWidth: 450,
                                                  imageUrl: profileImageUrl,
                                                  width: 65,
                                                  height: 65,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            ),
                                          )
                                        : Icon(
                                            Icons.person,
                                            size: 35,
                                            color: theme.primary,
                                          ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      //name
                                      Text(
                                        "${data['userName']}",
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      // email
                                      Text(
                                        "${data['email']}",
                                        style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      const SizedBox(height: 5),

                                      // user
                                      Container(
                                        decoration: BoxDecoration(
                                          color: theme.primaryFixed,
                                          borderRadius: BorderRadius.circular(
                                            50,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 15,
                                            vertical: 5,
                                          ),
                                          child: Text(
                                            "${data['activeRole']}".isNotEmpty
                                                ? "${data['activeRole']![0].toUpperCase()}${data['activeRole'].substring(1)}"
                                                : "",
                                            style: TextStyle(
                                              color: theme.primary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                Icon(
                                  Icons.navigate_next_outlined,
                                  color: theme.primary,
                                  size: 30,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    openBuilder: (context, closeContainer) {
                      return const UProfile2Page();
                    },
                  ),

                  const SizedBox(height: 15),

                  // second small widget------------------------------------------------------------
                  Row(
                    children: List.generate(items.length, (index) {
                      final item = items[index];

                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            // color: theme.onPrimary,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.grey.withValues(alpha: 0.15),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12.withValues(alpha: 0.05),
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: OpenContainer(
                            transitionDuration: const Duration(
                              milliseconds: 500,
                            ),
                            closedShape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            openShape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(60),
                            ),
                            closedColor: theme.onPrimary,

                            openColor: theme.onPrimary,
                            closedBuilder: (context, action) {
                              final theme = Theme.of(context).colorScheme;
                              return Container(
                                color: theme.onPrimary,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        item['icon'] as IconData,
                                        color: theme.primary,
                                        size: 30,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        item['title'] as String,
                                        style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            openBuilder: (context, closeContainer) {
                              return item['page'] as Widget;
                            },
                          ),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 20),

                  //become a seller button------------------------------------------------------------
                  StreamBuilder(
                    stream: _sellerApplicationStream,
                    builder: (context, sellerSnapshot) {
                      if (sellerSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const SizedBox(
                          height: 110,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      if (sellerSnapshot.hasError) {
                        return const SizedBox(
                          height: 110,
                          child: Center(
                            child: Text('Unable to load seller status'),
                          ),
                        );
                      }

                      if (!sellerSnapshot.hasData ||
                          sellerSnapshot.data!.docs.isEmpty) {
                        return _buildSellerCard(
                          context,
                          status: 'none',
                          data: data,
                        );
                      }

                      final application = sellerSnapshot.data!.docs.first
                          .data();

                      final status = application['status'] as String? ?? 'none';

                      return _buildSellerCard(
                        context,
                        status: status,
                        data: data,
                      );
                    },
                  ),

                  const SizedBox(height: 15),

                  // fourth column------------------------------------------------------------
                  Container(
                    decoration: BoxDecoration(
                      color: theme.onPrimary,
                      borderRadius: BorderRadius.circular(20),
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
                        vertical: 5,
                      ),
                      child: Column(
                        children: List.generate(items2.length, (index) {
                          final item2 = items2[index];

                          return Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              splashColor: Colors.black.withValues(alpha: 0.08),
                              highlightColor: Colors.black.withValues(
                                alpha: 0.06,
                              ),
                              onTap: () {
                                goTo(item2);
                              },
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 5,
                                    ),

                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Icon(
                                          item2['icon'] as IconData,
                                          color: theme.secondary,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 15),
                                        Expanded(
                                          child: Text(
                                            item2['title'] as String,
                                            style: TextStyle(
                                              color: theme.primary,
                                              fontWeight: FontWeight.w400,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          item2['iconarrow'] as IconData,
                                          color: theme.secondary,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),

                                  // if (index != items2.length - 1)
                                  //   Divider(
                                  //     height: 1,
                                  //     thickness: 1,
                                  //     color: Colors.grey.withValues(alpha: 0.15),
                                  //   ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // logout button
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      child: Text("Logout"),
                      onPressed: () async {
                        await _auth.logout();

                        if (!context.mounted) return;

                        Navigator.pushReplacement(
                          context,
                          CupertinoPageRoute(builder: (_) => const LoginPage()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // create widget
  Widget _buildSellerCard(
    BuildContext context, {
    required String status,
    required Map<String, dynamic> data,
  }) {
    final theme = Theme.of(context).colorScheme;

    String title;
    String description;
    String buttonText;
    IconData icon;

    switch (status) {
      case 'pending':
        title = 'Application Under Review';
        description =
            'Your seller application is being\n'
            'reviewed by our admin.';
        buttonText = 'Pending...';
        icon = Icons.hourglass_top_rounded;
        break;

      case 'rejected':
        title = 'Application Rejected';
        description =
            'Please review the reason\n'
            'and submit again.';
        buttonText = 'Resubmit';
        icon = Icons.cancel_outlined;
        break;

      case 'approved':
        title = "You're a Seller!";
        description = 'Your seller account is ready.';
        buttonText = 'Sell Now';
        icon = Icons.storefront_outlined;
        break;

      default:
        title = 'Become a Seller';
        description =
            'Start selling on APUMart\n'
            'today and reach more customers!';
        buttonText = 'Sell Now';
        icon = Icons.store_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 55, color: theme.primary),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),

                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      color: theme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 5),

                  ElevatedButton(
                    onPressed: () {
                      handleSellNow(status, data);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.tertiary,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          buttonText,
                          style: TextStyle(color: theme.primary),
                        ),
                        // const SizedBox(width: 10,height: 50,),
                        Icon(Icons.arrow_forward, color: theme.primary),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 5),

            Image.asset('assets/profile_image2.png', width: 110),
          ],
        ),
      ),
    );
  }
}
