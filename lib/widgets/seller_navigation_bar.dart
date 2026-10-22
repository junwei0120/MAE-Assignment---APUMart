import 'dart:ui';

import 'package:curved_labeled_navigation_bar/curved_navigation_bar.dart';
import 'package:curved_labeled_navigation_bar/curved_navigation_bar_item.dart';
import 'package:flutter/material.dart';

class SellerNavigationBarPage extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
    final int messageCount;

  const SellerNavigationBarPage({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.messageCount,
  });

   Widget _countedIcon(IconData icon, int count, Color color) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        if (count > 0)
          Positioned(
            right: -5,
            top: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : count.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Padding(
        padding: const EdgeInsets.only(left: 25,right: 25,bottom: 20),
        child: ClipRRect(
          borderRadius: BorderRadiusGeometry.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.surfaceBright.withValues(alpha: 0.18),width: 1),
                borderRadius: BorderRadius.circular(28.99)
              ),
              child: SizedBox(
                height: 70,
                child: CurvedNavigationBar(
                  iconPadding: 0,
                  index: currentIndex,
                  onTap: onDestinationSelected,
                  color: const Color.fromARGB(
                    255,
                    52,
                    52,
                    52,
                  ).withValues(alpha: 0.15),
                  buttonBackgroundColor: Colors.transparent,
                  animationDuration: Duration(milliseconds: 550),
                  height: MediaQuery.viewPaddingOf(context).top + 70,
                  backgroundColor: Colors.transparent,
                  items: [
                    CurvedNavigationBarItem(
                      child: Icon(Icons.home_outlined, color: theme.primary),
                      label: "Home",labelStyle: TextStyle(fontSize: 13)
                    ),
                    CurvedNavigationBarItem(
                      child: _countedIcon(
                          Icons.message_outlined,
                          messageCount,
                          theme.primary,
                        ),
                      label: "Message",labelStyle: TextStyle(fontSize: 13)
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(
                        Icons.add_circle_outline,
                        color: theme.primary,
                      ),
                      label: "Product",labelStyle: TextStyle(fontSize: 13)
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(Icons.shopping_cart, color: theme.primary),
                      label: "Order",labelStyle: TextStyle(fontSize: 13)
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(Icons.person, color: theme.primary),
                      label: "Me",labelStyle: TextStyle(fontSize: 13)
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }
}
