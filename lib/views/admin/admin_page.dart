import 'package:apumart/views/admin/admin_analytics_page.dart';
import 'package:apumart/views/admin/admin_category_page.dart';
import 'package:apumart/views/admin/admin_complaints_page.dart';
import 'package:apumart/views/admin/admin_dashboard_page.dart';
import 'package:apumart/views/admin/admin_product_management_page.dart';
import 'package:apumart/views/admin/admin_seller_applications_page.dart';
import 'package:apumart/views/admin/admin_subcategory_page.dart';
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
  bool _isSidebarCollapsed = false;

  static const _titles = [
    'Dashboard',
    'Manage Users',
    'Seller Applications',
    'Manage Products',
    'Category',
    'Sub-Category',
    'Reports & Complaints',
    'System Analytics',
  ];

  static const _pages = <Widget>[
    AdminDashboardPage(),
    AdminUserManagementPage(),
    AdminSellerApplicationsPage(),
    AdminProductManagementPage(),
    AdminCategoryPage(),
    AdminSubCategoryPage(),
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
    setState(() => _isSidebarCollapsed = !_isSidebarCollapsed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isMobile = MediaQuery.of(context).size.width < 800;

    final scaffoldBg = brightness == Brightness.light
        ? colors.surfaceContainerLow
        : colors.surface;

    final double sidebarWidth = _isSidebarCollapsed ? 80.0 : 260.0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: scaffoldBg,
      appBar: AdminAppBar(
        title: _titles[_index],
        isMobile: isMobile,
        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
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
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 0 : AdminDesign.lg,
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
      // 👇 Bottom nav now has "Reports" instead of "More"
      
      bottomNavigationBar: isMobile
          ? NavigationBar(
              selectedIndex: _index >= 6
                  ? 4
                  : _index >= 3
                      ? 3
                      : _index,
              onDestinationSelected: (i) {
                const pageIndexes = [0, 1, 2, 3, 6];
                _onSelect(pageIndexes[i]);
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
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home, color: colors.primary),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people, color: colors.primary),
                  label: 'Users',
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront, color: colors.primary),
                  label: 'Sellers',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2, color: colors.primary),
                  label: 'Products',
                ),
                NavigationDestination(
                  icon: Icon(Icons.report_problem_outlined),
                  selectedIcon: Icon(Icons.report_problem_outlined, color: colors.primary),
                  label: 'Reports',
                ),
              ],
            )
          : null,

    );
  }
}