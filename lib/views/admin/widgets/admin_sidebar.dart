import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:flutter/material.dart';

class AdminSidebar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;
  final bool isDrawer;

  const AdminSidebar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.isCollapsed = false,
    required this.onToggleCollapse,
    this.isDrawer = false,
  });

  static const items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Dashboard'),
    (
      icon: Icons.people_outline,
      activeIcon: Icons.people,
      label: 'Manage Users',
    ),
    (
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront,
      label: 'Seller Apps',
    ),
    (
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
      label: 'Products',
    ), 
    (
      icon: Icons.category_outlined,
      activeIcon: Icons.category_outlined,
      label: 'Category',
    ),
    (
      icon: Icons.category_sharp,
      activeIcon: Icons.category_sharp,
      label: 'Sub-Category',
    ), 
    (
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: 'Reports',
    ),
    (
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics,
      label: 'Analytics',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final bgColor = brightness == Brightness.light
        ? colors.surfaceContainerLowest
        : colors.surfaceContainer;

    return Material(
      color: bgColor,
      child: SafeArea(
        child: Column(
          children: [
            // Header (Logo + Title + Toggle Button)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCollapsed ? AdminDesign.sm : AdminDesign.lg,
                vertical: AdminDesign.lg,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: isCollapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  // Logo & Title
                  if (!isCollapsed)
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'icon/app_icon.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.admin_panel_settings,
                              color: colors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: AdminDesign.md),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APU Mart',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.3,
                                color: colors.onSurface,
                              ),
                            ),
                            Text(
                              'Admin Console',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    // Only icon when collapsed
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings,
                        color: colors.primary,
                        size: 20,
                      ),
                    ),

                  // Collapse Toggle Button
                  if (!isCollapsed)
                    IconButton(
                      icon: Icon(
                        isDrawer ? Icons.close : Icons.chevron_left,
                        size: 20,
                      ),
                      onPressed: onToggleCollapse,
                      tooltip: 'Collapse menu',
                      color: colors.onSurfaceVariant,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),

            // Expand Button (only visible when collapsed, at the top)
            if (isCollapsed)
              Padding(
                padding: const EdgeInsets.only(top: AdminDesign.sm),
                child: IconButton(
                  icon: const Icon(Icons.chevron_right, size: 20),
                  onPressed: onToggleCollapse,
                  tooltip: 'Expand menu',
                  color: colors.onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                ),
              ),

            const SizedBox(height: AdminDesign.sm),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: isCollapsed ? 8 : AdminDesign.sm,
                ),
                children: [
                  if (!isCollapsed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AdminDesign.sm,
                        AdminDesign.md,
                        AdminDesign.sm,
                        AdminDesign.sm,
                      ),
                      child: Text(
                        'NAVIGATION',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ...List.generate(items.length, (i) {
                    final selected = selectedIndex == i;
                    final item = items[i];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Material(
                        color: selected
                            ? colors.primary.withValues(alpha: 0.10)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          AdminDesign.radiusSm,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AdminDesign.radiusSm,
                          ),
                          onTap: () => onItemSelected(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AdminDesign.md,
                              vertical: AdminDesign.md,
                            ),
                            child: Row(
                              mainAxisAlignment: isCollapsed
                                  ? MainAxisAlignment.center
                                  : MainAxisAlignment.start,
                              children: [
                                Icon(
                                  selected ? item.activeIcon : item.icon,
                                  size: 20,
                                  color: selected
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                if (!isCollapsed) ...[
                                  const SizedBox(width: AdminDesign.md),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: selected
                                            ? colors.primary
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
