import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:apumart/services/database/chat_service.dart';
import 'package:apumart/widgets/seller_navigation_bar.dart';
import 'package:apumart/views/seller/seller_add_product_page.dart';
import 'package:apumart/views/seller/seller_home_page.dart';
import 'package:apumart/views/seller/seller_me_page.dart';
import 'package:apumart/views/seller/seller_message_page.dart';
import 'package:apumart/views/seller/seller_order_page.dart';
import 'package:apumart/views/seller/seller_profile_page.dart';
import 'package:apumart/views/shared/notification_his_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerPage extends StatefulWidget {
  const SellerPage({super.key});

  @override
  State<SellerPage> createState() => _SellerPageState();
}

class _SellerPageState extends State<SellerPage> {
  final PageController pageController = PageController();

  final User? user = FirebaseAuth.instance.currentUser;

  final _firestore = FirebaseFirestore.instance;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>>
  _sellerDocumentStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _notificationStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _chatStream;

  int currentIndex = 0;

  List<Widget> get pages => [
    ShomePage(
      onViewOrders: () => _showPage(3),
      onManageProducts: () => _showPage(2),
    ),
    const SMessagePage(),
    const SAddproductPage(),
    const SOrderPage(),
    const SMePage(),
  ];

  void _showPage(int index) {
    setState(() => currentIndex = index);
  }

  @override
  void initState() {
    super.initState();

    //init one user document
    _sellerDocumentStream = _firestore
        .collection("sellers")
        .doc(user!.uid)
        .snapshots();

    _notificationStream = _firestore
        .collection("notification")
        .doc(user!.uid)
        .collection("items")
        .where('isRead', isEqualTo: false)
        .snapshots();
    _chatStream = ChatService().getMyChats();
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        // backgroundColor: theme.surface,
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(
            children: [
              StreamBuilder(
                stream: _sellerDocumentStream,
                builder: (context, sellerSnapshot) {
                  if (sellerSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.inversePrimary,
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                    );
                  }

                  if (sellerSnapshot.hasError) {
                    return const SizedBox.shrink();
                  }

                  if (!sellerSnapshot.hasData || !sellerSnapshot.data!.exists) {
                    return const Center(child: Text("Seller account not found"),);
                  }

                  final data = sellerSnapshot.data?.data() ?? {};

                  final profileImage = data['profileImage'];

                  final userName = data['userName'];

                  final shopName = data['shopName'];

                  final hasProfileImage =
                      profileImage != null && profileImage['url'] != null;

                  final String? profileImageUrl =
                      profileImage is Map<String, dynamic>
                      ? profileImage['url'] as String?
                      : null;

                  return Row(
                    children: [
                      // profile Image------------------------------------------------------------
                      Container(
                        margin: EdgeInsets.only(left: 5),
                        child: OpenContainer(
                          transitionDuration: const Duration(milliseconds: 500),

                          // Shape of the profile button
                          closedShape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                          closedElevation: 0,
                          openElevation: 0,

                          // Shape after opening
                          openShape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),

                          // Don't let OpenContainer add its own background
                          closedColor: Colors.transparent,
                          openColor: Colors.transparent,

                          // Small profile button
                          closedBuilder: (context, openContainer) {
                            return Container(
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.inversePrimary,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: hasProfileImage
                                  ? CachedNetworkImage(
                                      imageUrl: profileImageUrl!,
                                      width: 45,
                                      height: 45,
                                      memCacheWidth: 300,
                                      memCacheHeight: 300,
                                      fit: BoxFit.cover,

                                      placeholder: (context, url) {
                                        return Center(
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.grey[100],
                                            ),
                                          ),
                                        );
                                      },

                                      errorWidget: (context, url, error) {
                                        return Icon(
                                          Icons.person_rounded,
                                          size: 25,
                                          color: theme.primary,
                                        );
                                      },
                                    )
                                  : Icon(
                                      Icons.person_rounded,
                                      size: 25,
                                      color: theme.primary,
                                    ),
                            );
                          },

                          // Page that opens
                          openBuilder: (context, closeContainer) {
                            return const SProfilePage();
                          },
                        ),
                      ),

                      SizedBox(width: 10),

                      // user and shop Name-----------------------------------------------------
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "$shopName",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primary,
                            ),
                          ),
                          Text(
                            "$userName",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        actions: [
          StreamBuilder(
            stream: _notificationStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Icon(Icons.error, color: Colors.red);
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              final notificationDocs = docs.where((doc) {
                final data = doc.data();
                return data['type'] != 'chat';
              }).toList();

              final length = notificationDocs.length;

              //List<QueryDocumentSnapshot<Map<String, dynamic>>>
              final nitificaitiondata = notificationDocs;

              //final quertdata = snapshot.data;

              return Padding(
                padding: const EdgeInsets.only(right: 5),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          CupertinoPageRoute(
                            builder: (_) => NotificationHisPage(
                              notificationData: nitificaitiondata,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.notifications_outlined, size: 30),
                    ),

                    if (length > 0)
                      Positioned(
                        right: 5,
                        top: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            length > 99 ? '99+' : length.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],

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

      // change navigation bar page
      body: PageTransitionSwitcher(
        duration: const Duration(milliseconds: 380),
        transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
          final animation = CurvedAnimation(
            parent: primaryAnimation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey(currentIndex),
          child: pages[currentIndex],
        ),
      ),

      
      bottomNavigationBar: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _chatStream,
        builder: (context, chatSnapShot) {
          final messageCount =
              chatSnapShot.data?.docs.fold<int>(0, (total, chat) {
                final unreadCounts = chat.data()['unreadCount'];
                final unreadCount = unreadCounts is Map
                    ? unreadCounts[user!.uid]
                    : null;
                return total + (unreadCount is num ? unreadCount.toInt() : 0);
              }) ??
              0;
          return SellerNavigationBarPage(
            currentIndex: currentIndex,
            messageCount: messageCount,
            onDestinationSelected: (value) {
              setState(() {
                currentIndex = value;
              });
            },
          );
        },
      ),
    );
  }
}
