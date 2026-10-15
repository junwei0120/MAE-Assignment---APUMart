import 'dart:ui';

import 'package:curved_labeled_navigation_bar/curved_navigation_bar.dart';
import 'package:curved_labeled_navigation_bar/curved_navigation_bar_item.dart';
import 'package:flutter/material.dart';

class SellerNavigationBarPage extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  const SellerNavigationBarPage({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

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
                      label: "Home",
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(
                        Icons.message_outlined,
                        color: theme.primary,
                      ),
                      label: "Message",
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(
                        Icons.add_circle_outline,
                        color: theme.primary,
                      ),
                      label: "Add PDT",
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(Icons.shopping_cart, color: theme.primary),
                      label: "Order",
                    ),
                    CurvedNavigationBarItem(
                      child: Icon(Icons.person, color: theme.primary),
                      label: "Me",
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
