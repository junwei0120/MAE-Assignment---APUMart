import 'package:apumart/views/admin/admin_profile_page.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/shared/notification_his_page.dart';
import 'package:flutter/material.dart';

class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onMenuPressed;
  final bool isMobile;
  final String title;

  const AdminAppBar({
    super.key,
    required this.onMenuPressed,
    required this.isMobile,
    this.title = 'Admin',
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final bgColor = brightness == Brightness.light
        ? colors.surfaceContainerLowest
        : colors.surfaceContainerHigh;

    return AppBar(
      backgroundColor: bgColor,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(
        bottom: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      // 👇 FIX: Add padding after the burger menu
      titleSpacing: isMobile ? 0 : 16,
      leading: isMobile
          ? IconButton(
              tooltip: 'Open menu',
              icon: const Icon(Icons.menu),
              onPressed: onMenuPressed,
              color: colors.onSurfaceVariant,
            )
          : null,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: colors.onSurface,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotificationHisPage()),
          ),
          icon: const Icon(Icons.notifications_none),
          color: colors.onSurfaceVariant,
        ),
        IconButton(
          tooltip: 'Profile',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminProfilePage()),
          ),
          icon: const Icon(Icons.account_circle_outlined),
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: AdminDesign.sm),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}