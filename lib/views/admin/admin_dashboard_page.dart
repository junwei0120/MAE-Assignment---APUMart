import 'package:apumart/viewmodels/admin/admin_dashboard_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_stat_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminDashboardViewModel()..loadStats(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminDashboardViewModel>();
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isWide = MediaQuery.of(context).size.width >= 900;

    // 1. LOADING STATE
    if (vm.statsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 2. ERROR STATE
    if (vm.statsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: colors.error),
              const SizedBox(height: 16),
              Text(
                'Could not load dashboard',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                vm.statsError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: vm.loadStats, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    // 3. DASHBOARD UI
    return Scaffold(
      backgroundColor: brightness == Brightness.light
          ? colors.surfaceContainerLow
          : colors.surface,
      body: RefreshIndicator(
        onRefresh: vm.loadStats,
        child: ListView(
          padding: const EdgeInsets.all(AdminDesign.xl),
          children: [
            // WELCOME HEADER
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, Admin',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Here is what is happening in your marketplace today.',
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // STATS GRID
            GridView.count(
              crossAxisCount: isWide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AdminDesign.lg,
              mainAxisSpacing: AdminDesign.lg,
              childAspectRatio: isWide ? 1.3 : 1.15,
              children: [
                AdminStatCard(
                  label: 'Total Users',
                  value: '${vm.totalUsers}',
                  icon: Icons.people_outline,
                  accent: const Color(0xFF4F8EF7),
                ),
                AdminStatCard(
                  label: 'Total Products',
                  value: '${vm.totalProducts}',
                  icon: Icons.inventory_2_outlined,
                  accent: const Color(0xFF22C55E),
                ),
                AdminStatCard(
                  label: 'Pending Products',
                  value: '${vm.pendingProducts}',
                  icon: Icons.pending_actions_outlined,
                  accent: const Color(0xFFF59E0B),
                ),
                AdminStatCard(
                  label: 'Pending Sellers',
                  value: '${vm.pendingSellerApps}',
                  icon: Icons.storefront_outlined,
                  accent: const Color(0xFFA855F7),
                ),
              ],
            ),

            const SizedBox(height: AdminDesign.xxl),
          ],
        ),
      ),
    );
  }
}
