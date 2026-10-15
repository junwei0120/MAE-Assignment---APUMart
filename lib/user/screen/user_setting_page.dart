import 'dart:ui';

import 'package:apumart/seller/screen/seller_about_page.dart';
import 'package:apumart/seller/screen/seller_display_page.dart';
import 'package:apumart/seller/screen/seller_local_notification.dart';
import 'package:apumart/seller/screen/seller_system_setting_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UserSettingPage extends StatefulWidget {
  const UserSettingPage({super.key});

  @override
  State<UserSettingPage> createState() => _UserSettingPageState();
}

class _UserSettingPageState extends State<UserSettingPage> {

    final itemss = [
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back_ios_new),
        ),
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("Settings"),
        centerTitle: true,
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
        child: SingleChildScrollView(
          child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 10),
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
        ),
        ),
    );
  }
}
