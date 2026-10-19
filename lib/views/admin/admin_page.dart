import 'package:apumart/views/admin/admin_analytics_page.dart';
import 'package:apumart/views/admin/admin_complaints_page.dart';
import 'package:apumart/views/admin/admin_dashboard_page.dart';
import 'package:apumart/views/admin/admin_product_management_page.dart';
import 'package:apumart/views/admin/admin_seller_applications_page.dart';
import 'package:apumart/views/admin/admin_user_management_page.dart';
import 'package:apumart/views/admin/widgets/admin_app_bar.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_sidebar.dart';
import 'package:flutter/material.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  // Collapse state for desktop
  bool _isSidebarCollapsed = false;

  static const _titles = [
    'Dashboard',
    'Manage Users',
    'Seller Applications',
    'Manage Products',
    'Reports & Complaints',
    'System Analytics',
  ];

  static const _pages = <Widget>[
    AdminDashboardPage(),
    AdminUserManagementPage(),
    AdminSellerApplicationsPage(),
    AdminProductManagementPage(),
    AdminComplaintsPage(),
    AdminAnalyticsPage(),
  ];

  void _onSelect(int index) {
    setState(() => _index = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  void _toggleSidebar() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isMobile = MediaQuery.of(context).size.width < 800;

    // Match the Notification page background
    final scaffoldBg = brightness == Brightness.light
        ? colors.surfaceContainerLow
        : colors.surface;

    // Sidebar width calculation
    final double sidebarWidth = _isSidebarCollapsed ? 80.0 : 260.0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: scaffoldBg,
      appBar: AdminAppBar(
        title: _titles[_index],
        isMobile: isMobile,
        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),

      // Mobile Drawer
      drawer: isMobile
          ? SizedBox(
              width: 280,
              child: AdminSidebar(
                selectedIndex: _index,
                onItemSelected: _onSelect,
                isCollapsed: false,
                isDrawer: true,
                onToggleCollapse: () => Navigator.pop(context),
              ),
            )
          : null,

      body: Row(
        children: [
          // Desktop Sidebar (with dynamic width)
          if (!isMobile)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              width: sidebarWidth,
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
              ),
              child: AdminSidebar(
                selectedIndex: _index,
                onItemSelected: _onSelect,
                isCollapsed: _isSidebarCollapsed,
                isDrawer: false,
                onToggleCollapse: _toggleSidebar,
              ),
            ),

          // Main Content Area
          Expanded(
            // 👇 THIS IS THE FIX: Adds padding around the page content
            // so it doesn't touch the sidebar or the screen edges.
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 0 : AdminDesign.lg,
                // Note: On desktop, we add a bit of horizontal padding.
                // On mobile, the pages themselves have internal padding
                // so we don't double it here.
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_index),
                  child: _pages[_index],
                ),
              ),
            ),
          ),
        ],
      ),

      // Mobile Bottom Nav
      bottomNavigationBar: isMobile
          ? NavigationBar(
              selectedIndex: _index > 3 ? 4 : _index,
              onDestinationSelected: (i) {
                if (i == 4) {
                  _scaffoldKey.currentState?.openDrawer();
                } else {
                  _onSelect(i);
                }
              },
              height: 68,
              backgroundColor: brightness == Brightness.light
                  ? colors.surfaceContainerLowest
                  : colors.surfaceContainer,
              surfaceTintColor: Colors.transparent,
              indicatorColor: colors.primary.withValues(alpha: 0.15),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [
                NavigationDestination(
                  icon: Icon(
                    Icons.home_outlined,
                    color: colors.onSurfaceVariant,
                  ),
                  selectedIcon: Icon(Icons.home, color: colors.primary),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.people_outline,
                    color: colors.onSurfaceVariant,
                  ),
                  selectedIcon: Icon(Icons.people, color: colors.primary),
                  label: 'Users',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.storefront_outlined,
                    color: colors.onSurfaceVariant,
                  ),
                  selectedIcon: Icon(Icons.storefront, color: colors.primary),
                  label: 'Sellers',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.inventory_2_outlined,
                    color: colors.onSurfaceVariant,
                  ),
                  selectedIcon: Icon(Icons.inventory_2, color: colors.primary),
                  label: 'Products',
                ),
                NavigationDestination(
                  icon: Icon(Icons.more_horiz, color: colors.onSurfaceVariant),
                  selectedIcon: Icon(Icons.more_horiz, color: colors.primary),
                  label: 'More',
                ),
              ],
            )
          : null,
    );
  }
}
