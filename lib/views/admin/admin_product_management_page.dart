import 'package:apumart/viewmodels/admin/admin_product_management_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_search_bar.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminProductManagementPage extends StatelessWidget {
  const AdminProductManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminProductManagementViewModel(),
      child: const _ProductManagementView(),
    );
  }
}

class _ProductManagementView extends StatelessWidget {
  const _ProductManagementView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminProductManagementViewModel>();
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
              // Title Row with Add Category button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manage Products',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Approve or reject seller submissions',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
               
                ],
              ),
              const SizedBox(height: AdminDesign.lg),

              AdminSearchBar(
                hint: 'Search by product name…',
                onChanged: vm.setSearchQuery,
              ),
              const SizedBox(height: AdminDesign.md),

              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ProductFilter.values.map((f) {
                    final label = switch (f) {
                      ProductFilter.all => 'All',
                      ProductFilter.pending => 'Pending',
                      ProductFilter.approved => 'Approved',
                      ProductFilter.rejected => 'Rejected',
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
        // List
        // ----------------------------------------------------------
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: vm.watchProducts(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final products = vm.applyFilters(snapshot.data!.docs);
              if (products.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products found',
                  subtitle: 'Try a different filter or search term.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AdminDesign.lg,
                  AdminDesign.sm,
                  AdminDesign.lg,
                  AdminDesign.xl,
                ),
                itemCount: products.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AdminDesign.sm),
                itemBuilder: (context, i) {
                  final doc = products[i];
                  final data = doc.data();
                  final name = (data['name'] ?? 'Product').toString();
                  final imageUrl = (data['coverImage'] ?? '').toString();
                  final status = (data['status'] ?? 'pending').toString();
                  final price = data['minPrice'];

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
                      onTap: () => _showProductDetails(context, vm, doc),
                      child: Container(
                        padding: const EdgeInsets.all(AdminDesign.md),
                        decoration: AdminDesign.cardDecoration(context),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AdminDesign.radiusSm,
                              ),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: imageUrl.isEmpty
                                    ? Container(
                                        color: colors.surfaceContainerHighest,
                                        child: Icon(
                                          Icons.image_outlined,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl: imageUrl,
                                        memCacheHeight: 450,
                                        memCacheWidth: 450,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => Container(
                                          color: colors.surfaceContainerHighest,
                                          child: Icon(
                                            Icons.image_outlined,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: AdminDesign.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    price is num
                                        ? 'RM ${price.toStringAsFixed(2)}'
                                        : 'Price not set',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AdminStatusPill(status: status),
                                ],
                              ),
                            ),
                            _ActionsPopup(
                              doc: doc,
                              vm: vm,
                              status: status,
                              colors: colors,
                            ),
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
  // DETAILS SHEET
  // ----------------------------------------------------------
  void _showProductDetails(
    BuildContext context,
    AdminProductManagementViewModel vm,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final colors = Theme.of(context).colorScheme;
    final status = (data['status'] ?? 'pending').toString();
    final name = (data['name'] ?? 'Product').toString();
    final imageUrl = (data['coverImage'] ?? '').toString();
    final brand = (data['brand'] ?? '-').toString();
    final description = (data['description'] ?? '-').toString();
    final category = (data['categoryName'] ?? '-').toString();
    final sellerId = (data['sellerId'] ?? '-').toString();
    final price = data['minPrice'];
    final stock = data['totalStock'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(AdminDesign.lg),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AdminDesign.lg),
            Center(child: AdminStatusPill(status: status)),
            const SizedBox(height: AdminDesign.md),
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
                child: CachedNetworkImage(
                  memCacheHeight: 450,
                  memCacheWidth: 450,
                  imageUrl: imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: AdminDesign.lg),
            Text(
              name,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Brand: $brand',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AdminDesign.lg),
            _infoTile(
              context,
              'Price',
              price is num ? 'RM ${price.toStringAsFixed(2)}' : '-',
            ),
            _infoTile(context, 'Stock', '$stock'),
            _infoTile(context, 'Category', category),
            _infoTile(context, 'Seller UID', sellerId),
            const SizedBox(height: AdminDesign.md),
            Text(
              'Description',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
            ),
            const SizedBox(height: AdminDesign.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AdminDesign.radiusSm,
                        ),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      final outcome = await vm.reject(doc);
                      if (!context.mounted) return;
                      if (outcome.ok) {
                        Toast.showSuccess(
                          'Product rejected',
                          context,
                          const Icon(Icons.done),
                        );
                      } else {
                        Toast.showError(
                          outcome.error ?? 'Failed',
                          context,
                          const Icon(Icons.error),
                        );
                      }
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AdminDesign.radiusSm,
                        ),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      final outcome = await vm.approve(doc);
                      if (!context.mounted) return;
                      if (outcome.ok) {
                        Toast.showSuccess(
                          'Product approved',
                          context,
                          const Icon(Icons.done),
                        );
                      } else {
                        Toast.showError(
                          outcome.error ?? 'Failed',
                          context,
                          const Icon(Icons.error),
                        );
                      }
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(BuildContext context, String label, String value) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AdminDesign.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

}

// ----------------------------------------------------------
// ACTIONS POPUP (still used in list view)
// ----------------------------------------------------------
class _ActionsPopup extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final AdminProductManagementViewModel vm;
  final String status;
  final ColorScheme colors;

  const _ActionsPopup({
    required this.doc,
    required this.vm,
    required this.status,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: 20, color: colors.onSurfaceVariant),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
      ),
      color: colors.surface,
      onSelected: (value) async {
        final outcome = value == 'approve'
            ? await vm.approve(doc)
            : await vm.reject(doc);
        if (!context.mounted) return;
        if (outcome.ok) {
          Toast.showSuccess(
            value == 'approve' ? 'Product approved' : 'Product rejected',
            context,
            const Icon(Icons.done),
          );
        } else {
          Toast.showError(
            outcome.error ?? 'Failed',
            context,
            const Icon(Icons.error),
          );
        }
      },
      itemBuilder: (_) => [
        if (status != 'approved')
          const PopupMenuItem(
            value: 'approve',
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.green, size: 18),
                SizedBox(width: 8),
                Text('Approve'),
              ],
            ),
          ),
        if (status != 'rejected')
          const PopupMenuItem(
            value: 'reject',
            child: Row(
              children: [
                Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                SizedBox(width: 8),
                Text('Reject'),
              ],
            ),
          ),
      ],
    );
  }
}
