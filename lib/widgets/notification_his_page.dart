// ignore_for_file: depend_on_referenced_packages, use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class NotificationHisPage extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> notificationData;

  const NotificationHisPage({super.key, this.notificationData = const []});

  @override
  State<NotificationHisPage> createState() => _NotificationHisPageState();
}

class _NotificationHisPageState extends State<NotificationHisPage> {
  final _firestore = FirebaseFirestore.instance;

  // show local notification list
  late List<QueryDocumentSnapshot<Map<String, dynamic>>> notifications;

  // show time format
  String formatNotificationTime(Timestamp? timestamp) {
    if (timestamp == null) {
      return '';
    }

    final date = timestamp.toDate();
    final now = DateTime.now();

    final difference = now.difference(date);

    // Less than 1 minute
    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    // Less than 1 hour
    if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
    }

    // Less than 24 hours
    if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    }

    // Yesterday
    if (difference.inDays == 1) {
      return 'Yesterday, ${DateFormat('h:mm a').format(date)}';
    }

    // Same year
    if (date.year == now.year) {
      return DateFormat('dd MMM, h:mm a').format(date);
    }

    // Older
    return DateFormat('dd MMM yyyy, h:mm a').format(date);
  }

  
  //reload the latest firebase firestore then get ui refresh
  Future<void> loadNotifications() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {

      final snapshot = await _firestore
          .collection("notification")
          .doc(user.uid)
          .collection("items")
          .orderBy("createdAt", descending: true)
          .get();

          // Filter out chat notifications
          final filteredNotifications = snapshot.docs.where((doc) {
            final data = doc.data();

            return data['type'] != 'chat';
          }).toList();

      if (!mounted) return;

      setState(() {
        notifications = filteredNotifications;
      });
    } catch (e) {
      if (!mounted) return;

      Toast.showError("Failed to load notifications: $e", context, Icon(Icons.error));
    }
  }
  


  
  // mark as read
  Future<void> markAsRead(String notificationId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

     try {
      await _firestore
          .collection("notification")
          .doc(user.uid)
          .collection("items")
          .doc(notificationId)
          .update({
        'isRead': true,
      });


      // Reload the list so UI gets the latest Firestore data
      await loadNotifications();

    } catch (e) {
      if (!mounted) return;

      Toast.showError("Failed to load notifications: $e", context, Icon(Icons.error));
    }
  }

  @override
  void initState() {
    super.initState();

    notifications = List.from(widget.notificationData);

    loadNotifications();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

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
          "Notification",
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

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: notifications.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: 100),
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 100,
                      color: Colors.grey,
                    ),
                    const SizedBox(
                      height: 70,
                      child: Center(
                        child: Text(
                          "No Notification",
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    
                    //QueryDocumentSnapshot<Map<String, dynamic>>
                    final notification = notifications[index];

                    //Map<String, dynamic> 
                    final data = notification.data();

                    final String title = data['title'] ?? '';
                    final String message = data['message'] ?? '';
                    final bool isRead = data['isRead'] ?? false;

                    final Timestamp? timestamp =
                        data['createdAt'] is Timestamp
                        ? data['createdAt'] as Timestamp
                        : null;

                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: GestureDetector(
                        onTap: (){
                          markAsRead(notification.id);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.onPrimary,

                            borderRadius: BorderRadius.circular(20),

                            border: Border.all(
                              color: isRead
                                  ? Colors.grey.withValues(alpha: 0.15)
                                  : theme.primary.withValues(alpha: 0.25),
                            ),

                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12.withValues(alpha: 0.12),
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Container(
                              width: 45,
                              height: 45,

                              decoration: BoxDecoration(
                                shape: BoxShape.circle,

                                color: isRead
                                    ? Colors.grey.withValues(alpha: 0.12)
                                    : theme.primary.withValues(alpha: 0.12),
                              ),
                              child: Icon(
                                Icons.notifications_outlined,

                                color: isRead ? Colors.grey : theme.primary,
                              ),
                            ),
                            title: Text(
                              title,

                              style: TextStyle(
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,

                                fontSize: 15,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    message,

                                    style: TextStyle(color: Colors.grey[600]),
                                  ),

                                  const SizedBox(height: 6),

                                  Text(
                                    formatNotificationTime(timestamp),

                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: !isRead
                                ? Container(
                                    width: 9,
                                    height: 9,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
