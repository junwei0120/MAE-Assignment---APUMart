import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:apumart/views/buyer/user_home_page.dart';

import 'package:apumart/widgets/user_navigation_bar.dart';
import 'package:apumart/services/database/cart_service.dart';
import 'package:apumart/services/database/chat_service.dart';
import 'package:apumart/services/database/favorites_service.dart';
import 'package:apumart/views/buyer/user_cart_page.dart';
import 'package:apumart/views/buyer/user_favourite_page.dart';
import 'package:apumart/views/buyer/user_message_page.dart';
import 'package:apumart/views/buyer/user_profile2_page.dart';
import 'package:apumart/views/buyer/user_profile_page.dart';
import 'package:apumart/views/shared/notification_his_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  final User? user = FirebaseAuth.instance.currentUser;

  final PageController pageController = PageController();

  final _firestore = FirebaseFirestore.instance;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userDocumentStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _notificationStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _cartStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _chatStream;
  late final Stream<Set<String>> _favoriteStream;

  int currentIndex = 0;

  final List<Widget> pages = const [
    UhomePage(),
    UMessagePage(),
    UFavouritePage(),
    UCartPage(),
    UProfilePage(),
  ];

  @override
  void initState() {
    super.initState();

    //init one user document
    _userDocumentStream = _firestore
        .collection("users")
        .doc(user!.uid)
        .snapshots();

    _notificationStream = _firestore
        .collection("notification")
        .doc(user!.uid)
        .collection("items")
        .where('isRead', isEqualTo: false)
        .snapshots();
    _cartStream = CartService.watchItems();
    _chatStream = ChatService().getMyChats();
    _favoriteStream = FavoritesService.watchIds();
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
        title: SizedBox(
          height: 45,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/logo_horizontal.png',
              fit: BoxFit.contain,
            ),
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

              return Stack(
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
              );
            },
          ),

          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _userDocumentStream,
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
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

              if (userSnapshot.hasError) {
                return const SizedBox.shrink();
              }

              if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                return const SizedBox.shrink();
              }

              final data = userSnapshot.data!.data() ?? {};

              final profileImage = data['profileImage'];

              final hasProfileImage =
                  profileImage != null && profileImage['url'] != null;

              final String? profileImageUrl =
                  profileImage is Map<String, dynamic>
                  ? profileImage['url'] as String?
                  : null;

              return Container(
                margin: EdgeInsets.only(right: 8),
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
                    return const UProfile2Page();
                  },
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
        builder: (context, chatSnapshot) {
          final messageCount =
              chatSnapshot.data?.docs.fold<int>(0, (total, chat) {
                final unreadCounts = chat.data()['unreadCount'];
                final unreadCount = unreadCounts is Map
                    ? unreadCounts[user!.uid]
                    : null;
                return total + (unreadCount is num ? unreadCount.toInt() : 0);
              }) ??
              0;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _cartStream,
            builder: (context, cartSnapshot) {
              final cartCount =
                  cartSnapshot.data?.docs.fold<int>(0, (total, item) {
                    final quantity = item.data()['quantity'];
                    return total + (quantity is num ? quantity.toInt() : 1);
                  }) ??
                  0;

              return StreamBuilder<Set<String>>(
                stream: _favoriteStream,
                builder: (context, favoriteSnapshot) => NavigationBarPage(
                  currentIndex: currentIndex,
                  favoriteCount: favoriteSnapshot.data?.length ?? 0,
                  messageCount: messageCount,
                  cartCount: cartCount,
                  onDestinationSelected: (value) {
                    setState(() {
                      currentIndex = value;
                    });
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
