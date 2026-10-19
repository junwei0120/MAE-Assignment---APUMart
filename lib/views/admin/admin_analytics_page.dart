import 'package:apumart/viewmodels/admin/admin_analytics_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_stat_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminAnalyticsPage extends StatelessWidget {
  const AdminAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminAnalyticsViewModel()..load(),
      child: const _AnalyticsView(),
    );
  }
}

class _AnalyticsView extends StatelessWidget {
  const _AnalyticsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminAnalyticsViewModel>();
    final colors = Theme.of(context).colorScheme;
    final isWide = MediaQuery.of(context).size.width >= 900;

    if (vm.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.error != null) {
      return Center(child: Text('Error: ${vm.error}'));
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          padding: const EdgeInsets.all(AdminDesign.lg),
          children: [
            // 1. HEADER
            Text(
              'System Analytics',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Marketplace performance at a glance',
              style: TextStyle(fontSize: 13.5, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AdminDesign.xl),

            // 2. KPI GRID
            GridView.count(
              crossAxisCount: isWide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AdminDesign.lg,
              mainAxisSpacing: AdminDesign.lg,
              childAspectRatio: isWide ? 1.3 : 1.15,
              children: [
                AdminStatCard(
                  label: 'New Users (30d)',
                  value: '+${vm.newUsers}',
                  icon: Icons.person_add_outlined,
                  accent: const Color(0xFF4F8EF7),
                ),
                AdminStatCard(
                  label: 'New Products (30d)',
                  value: '+${vm.newProducts}',
                  icon: Icons.add_box_outlined,
                  accent: const Color(0xFF22C55E),
                ),
                AdminStatCard(
                  label: 'Total Users',
                  value: '${vm.totalUsers}',
                  icon: Icons.people_outline,
                  accent: const Color(0xFFA855F7),
                ),
                AdminStatCard(
                  label: 'Open Complaints',
                  value: '${vm.complaints}',
                  icon: Icons.report_problem_outlined,
                  accent: const Color(0xFFEF4444),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // 3. REVENUE OVERVIEW
            Text(
              'Revenue Overview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(AdminDesign.lg),
              decoration: AdminDesign.cardDecoration(context),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.attach_money,
                      color: colors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AdminDesign.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RM ${vm.totalRevenue.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          'Total Revenue from ${vm.ordersCount} paid orders',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // 4. TOP CATEGORIES
            Text(
              'Top Product Categories',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(AdminDesign.lg),
              decoration: AdminDesign.cardDecoration(context),
              child: vm.topCategories.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No order data yet.',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                    )
                  : Column(
                      children: vm.topCategories.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AdminDesign.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    entry.key,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  Text(
                                    '${entry.value.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Progress Bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: entry.value / 100,
                                  minHeight: 8,
                                  backgroundColor:
                                      colors.surfaceContainerHighest,
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),

            const SizedBox(height: AdminDesign.xxl),
          ],
        ),
      ),
    );
  }
}
