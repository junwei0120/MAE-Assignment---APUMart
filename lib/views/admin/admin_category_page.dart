// ignore_for_file: use_build_context_synchronously

import 'package:apumart/viewmodels/admin/admin_action_outcome.dart';
import 'package:apumart/viewmodels/admin/admin_product_management_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_search_bar.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminCategoryPage extends StatefulWidget {
  const AdminCategoryPage({super.key});

  @override
  State<AdminCategoryPage> createState() => _AdminCategoryPageState();
}

class _AdminCategoryPageState extends State<AdminCategoryPage> {

  final TextEditingController nameCtrl = TextEditingController();

  final TextEditingController searchCategory = TextEditingController();

  String _searchText = '';

  final _firestore = FirebaseFirestore.instance;

  Future<void> addCategory(String cate) async {
    try {
      await _firestore.collection("category").doc(cate).set({
        'category': cate,
        'createdAt': DateTime.now(),
      });
      Navigator.pop(context);
      Toast.showSuccess('$cate added', context, Icon(Icons.done));
    } catch (e) {
      ActionOutcome(error: e.toString());
    }
  }

  void _showCreateCategoryDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Text(
          'New Category',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              hintText: 'e.g. Electronics',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              addCategory(nameCtrl.text);
              nameCtrl.clear();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final fillColor = brightness == Brightness.light
        ? colors.surfaceContainerLow
        : colors.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ----------------------------------------------------------
        // Header + Search 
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
                        'Manage Catogery',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create Catogery for seller and buyer',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => _showCreateCategoryDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Category'),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AdminDesign.lg,
                        vertical: AdminDesign.md,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AdminDesign.radiusSm,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AdminDesign.lg),

              TextField(
                controller: searchCategory,
                onChanged: (value) {
                  setState(() {
                    _searchText = value.trim().toLowerCase();
                  });
                },
                style: TextStyle(fontSize: 13.5, color: colors.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search by Category name...',
                  hintStyle: TextStyle(
                    fontSize: 13.5,
                    color: colors.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: fillColor,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AdminDesign.md + 2,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                    borderSide: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                    borderSide: BorderSide(color: colors.primary, width: 1.5),
                  ),
                ),
              ),

              const SizedBox(height: AdminDesign.md),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Row(
                  children: const [
                    Expanded(flex: 3, child: Text('Category name')),
                    Expanded(
                      flex: 4,
                      child: Text('Added Date', textAlign: TextAlign.center),
                    ),
                    SizedBox(
                      width: 60,
                      child: Text('Delete', textAlign: TextAlign.center),
                    ),
                  ],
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
            stream: _firestore.collection('category').orderBy('createdAt',descending: false) .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData) {
                return const Center(child: Text('No data found'));
              }

              final categories = snapshot.data!.docs;

              final filteredCategories = categories.where((doc) {
                final name =
                    (doc.data()['category'] ?? '').toString().toLowerCase();
               
                return name.contains(_searchText);
              }).toList();

              if (filteredCategories.isEmpty) {
                return Center(
                  child: Text(
                    _searchText.isEmpty
                        ? 'No categories added yet'
                        : 'No category found',
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredCategories.length,
                itemBuilder: (context, index) {
                  final category = filteredCategories[index];
                  final data = category.data();

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AdminDesign.md),
                      decoration: AdminDesign.cardDecoration(context),
                      child: Row(
                        children: [
                          // Must match the header's flex.
                          Expanded(
                            flex: 3,
                            child: Text(
                               '${index + 1}. ${data['category']?.toString() ?? ''}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              data['createdAt'] is Timestamp
                                  ? DateFormat('dd-MMM-yyyy').format(
                                      (data['createdAt'] as Timestamp).toDate(),
                                    )
                                  : '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                          SizedBox(
                            width: 60,
                            child: IconButton(
                              onPressed: () async {
                                await _firestore
                                    .collection('category')
                                    .doc(category.id)
                                    .delete();
                              },
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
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
}
