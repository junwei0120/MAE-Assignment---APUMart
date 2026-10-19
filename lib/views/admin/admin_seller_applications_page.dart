import 'package:apumart/viewmodels/admin/admin_seller_applications_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_search_bar.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminSellerApplicationsPage extends StatelessWidget {
  const AdminSellerApplicationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminSellerApplicationsViewModel(),
      child: const _SellerAppsView(),
    );
  }
}

class _SellerAppsView extends StatelessWidget {
  const _SellerAppsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminSellerApplicationsViewModel>();
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ----------------------------------------------------------
        // Header + Search + Filters
        // ----------------------------------------------------------
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminDesign.lg,
            AdminDesign.xl,
            AdminDesign.lg,
            AdminDesign.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seller Applications',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Review and approve new sellers',
                style: TextStyle(
                  fontSize: 13.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AdminDesign.lg),

              // Search Bar
              AdminSearchBar(
                hint: 'Search by shop name, user, or email…',
                onChanged: vm.setSearchQuery,
              ),
              const SizedBox(height: AdminDesign.md),

              // Filter Chips
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: SellerAppFilter.values.map((f) {
                    final label = switch (f) {
                      SellerAppFilter.all => 'All',
                      SellerAppFilter.pending => 'Pending',
                      SellerAppFilter.approved => 'Approved',
                      SellerAppFilter.rejected => 'Rejected',
                    };
                    final selected = vm.filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: AdminDesign.sm),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) => vm.setFilter(f),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: selected ? colors.onPrimary : colors.onSurface,
                        ),
                        selectedColor: colors.primary,
                        backgroundColor: colors.surfaceContainerHighest,
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // ----------------------------------------------------------
        // List of Applications
        // ----------------------------------------------------------
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: vm.watchApplications(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              // Apply filters and search
              final apps = vm.applyFilters(snapshot.data!.docs);

              if (apps.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No applications found',
                  subtitle: 'Try changing the filter or search query.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AdminDesign.lg,
                  AdminDesign.sm,
                  AdminDesign.lg,
                  AdminDesign.xl,
                ),
                itemCount: apps.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AdminDesign.sm),
                itemBuilder: (context, i) {
                  final doc = apps[i];
                  final data = doc.data();
                  final shopName = (data['shopName'] ?? 'Unknown Shop')
                      .toString();
                  final status = (data['status'] ?? 'pending').toString();

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
                      onTap: () => _showDetails(context, vm, data),
                      child: Container(
                        padding: const EdgeInsets.all(AdminDesign.md),
                        decoration: AdminDesign.cardDecoration(context),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: colors.primary.withValues(
                                alpha: 0.12,
                              ),
                              child: Text(
                                shopName.isNotEmpty
                                    ? shopName[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: AdminDesign.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    shopName,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    data['userName'] ?? data['email'] ?? '',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AdminStatusPill(status: status),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // Detail Dialog
  // ----------------------------------------------------------
  void _showDetails(
    BuildContext context,
    AdminSellerApplicationsViewModel vm,
    Map<String, dynamic> data,
  ) {
    final status = (data['status'] ?? 'pending').toString();
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Text(
          'Seller Application',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _info(context, 'Shop Name', data['shopName']),
              _info(context, 'Username', data['userName']),
              _info(context, 'Email', data['email']),
              _info(context, 'Phone', data['phone']),
              _info(context, 'Address', data['shopAddress']),
              _info(context, 'Description', data['shopDescription']),
              _info(context, 'Status', status),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          if (status == 'pending') ...[
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final outcome = await vm.reject(data);
                if (!context.mounted) return;
                _showOutcome(
                  context,
                  outcome.ok,
                  outcome.error,
                  'Application rejected',
                );
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Reject'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final outcome = await vm.approve(data);
                if (!context.mounted) return;
                _showOutcome(
                  context,
                  outcome.ok,
                  outcome.error,
                  'Application approved',
                );
              },
              child: const Text('Approve'),
            ),
          ],
        ],
      ),
    );
  }

  void _showOutcome(
    BuildContext context,
    bool ok,
    String? error,
    String successMessage,
  ) {
    if (ok) {
      Toast.showSuccess(successMessage, context, const Icon(Icons.done));
    } else {
      Toast.showError(error ?? 'Failed', context, const Icon(Icons.error));
    }
  }

  Widget _info(BuildContext context, String title, dynamic value) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AdminDesign.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value?.toString() ?? '-',
            style: TextStyle(fontSize: 13.5, color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}
