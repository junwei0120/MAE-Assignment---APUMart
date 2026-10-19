import 'package:apumart/viewmodels/admin/admin_complaints_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_search_bar.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminComplaintsPage extends StatelessWidget {
  const AdminComplaintsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminComplaintsViewModel(),
      child: const _ComplaintsView(),
    );
  }
}

class _ComplaintsView extends StatelessWidget {
  const _ComplaintsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminComplaintsViewModel>();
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
                'Reports & Complaints',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Resolve buyer issues and complaints',
                style: TextStyle(
                  fontSize: 13.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AdminDesign.lg),

              // Search Bar
              AdminSearchBar(
                hint: 'Search by category, message, or user…',
                onChanged: vm.setSearchQuery,
              ),
              const SizedBox(height: AdminDesign.md),

              // Filter Chips
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ComplaintFilter.values.map((f) {
                    final label = switch (f) {
                      ComplaintFilter.all => 'All',
                      ComplaintFilter.open => 'Open',
                      ComplaintFilter.resolved => 'Resolved',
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
        // Complaints List
        // ----------------------------------------------------------
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: vm.watchComplaints(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              // Apply filter + search
              final complaints = vm.applyFilters(snapshot.data!.docs);

              if (complaints.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.task_alt,
                  title: 'No complaints found',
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
                itemCount: complaints.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AdminDesign.sm),
                itemBuilder: (context, i) {
                  final doc = complaints[i];
                  final data = doc.data();
                  final status = (data['status'] ?? 'open').toString();

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
                      onTap: () => _showDetails(context, vm, doc.id, data),
                      child: Container(
                        padding: const EdgeInsets.all(AdminDesign.md),
                        decoration: AdminDesign.cardDecoration(context),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color:
                                    (status == 'resolved'
                                            ? Colors.green
                                            : Colors.orange)
                                        .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AdminDesign.radiusSm,
                                ),
                              ),
                              child: Icon(
                                status == 'resolved'
                                    ? Icons.check
                                    : Icons.report_problem_outlined,
                                size: 20,
                                color: status == 'resolved'
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                            const SizedBox(width: AdminDesign.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['category']?.toString() ?? 'Complaint',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    data['message']?.toString() ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
  // Details Dialog
  // ----------------------------------------------------------
  void _showDetails(
    BuildContext context,
    AdminComplaintsViewModel vm,
    String docId,
    Map<String, dynamic> data,
  ) {
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Text(
          'Customer Complaint',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _info(context, 'Issue Type', data['category']),
              _info(context, 'From', data['userName']),
              _info(context, 'Email', data['email']),
              _info(context, 'Complaint', data['message']),
              _info(context, 'Status', data['status']),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          if (data['status'] != 'resolved')
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final outcome = await vm.resolve(docId);
                if (!context.mounted) return;
                if (outcome.ok) {
                  Toast.showSuccess(
                    'Complaint resolved',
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
              child: const Text('Mark Resolved'),
            ),
        ],
      ),
    );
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
