// ignore_for_file: unused_field, use_build_context_synchronously
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminSubCategoryPage extends StatefulWidget {
  const AdminSubCategoryPage({super.key});

  @override
  State<AdminSubCategoryPage> createState() => _AdminSubCategoryPageState();
}

class _AdminSubCategoryPageState extends State<AdminSubCategoryPage> {
  
  final TextEditingController nameCtrl = TextEditingController();

  final TextEditingController searchCategory = TextEditingController();
  
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _cateQuery;

  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _subcateQuery;
  
  String _searchText = '';

  final _firestore = FirebaseFirestore.instance;

  String? _selectedCategoryId;
  String? _selectedCategoryname;

  Future<void> addCategory(String cate) async {

    try {
       if (_selectedCategoryId == null) {
         Toast.showError('Please field all and select category', context, Icon(Icons.error));
         return;
        }

      await _firestore
          .collection("category")
          .doc(_selectedCategoryId)
          .collection("sub-category")
          .doc(cate)
          .set({
            'sub-category': cate,
            'createdAt': DateTime.now(),
          });
      Navigator.pop(context);
      Toast.showSuccess('$cate added', context, Icon(Icons.done));
    } catch (e) {
       Toast.showError('Please field all', context, Icon(Icons.error));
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
        content: SizedBox(
          width: 500,
          child: Form(
            key: formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: StreamBuilder<
                      QuerySnapshot<Map<String, dynamic>>>(
                    stream: _cateQuery,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text('Failed to load categories');
                      }

                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }

                      final categories = snapshot.data!.docs;

                      return DropdownButtonFormField<String>(
                        initialValue: _selectedCategoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                        hint: const Text('Select category'),
                        items: categories.map((doc) {
                          final data = doc.data();

                          return DropdownMenuItem<String>(
                            value: doc.id,
                            child: Text(
                              data['category']?.toString() ?? doc.id,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if(value == null || value.isEmpty){
                            return;
                          }

                          final selectedDoc = categories.firstWhere(
                            (doc) => doc.id == value,
                          );

                          setState(() {
                            _selectedCategoryId = selectedDoc.id;
                            _selectedCategoryname = selectedDoc.data()['category']?.toString() ?? selectedDoc.id;
                          });
                        },
                        validator: (value) => value == null ? 'Please select a categiry' : null,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Sub-Category Name',
                      hintText: 'e.g. Smartphones',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Enter a subcategory name'
                            : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              addCategory(nameCtrl.text.toLowerCase().trim());
              nameCtrl.clear();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  void initState(){
    super.initState();

    _cateQuery = _firestore
              .collection('category')
              .snapshots();

    _subcateQuery = _firestore
                    .collectionGroup("sub-category")
                    .snapshots();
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
                        'Manage Sub-Catogery',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create Sub-Catogery for seller and buyer',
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
                    label: const Text('Add-Sub'),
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
                  hintText: 'Search by Sub-Category name...',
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
                    Expanded(flex: 3, child: Text('Sub name')),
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
            stream: _subcateQuery,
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

              final subcategories = snapshot.data?.docs ?? [];

              final filteredSubCategories = subcategories.where((doc) {
                final name = (doc.data()['sub-category'] ?? '')
                    .toString()
                    .toLowerCase();
                return name.contains(_searchText);
              }).toList();

              if (filteredSubCategories.isEmpty) {
                return Center(
                  child: Text(
                    _searchText.isEmpty
                        ? 'No Sub-categories added yet'
                        : 'No Sub-category found',
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredSubCategories.length,
                itemBuilder: (context, index) {
                  final subcategory = filteredSubCategories[index];
                  final data = subcategory.data();

                  // parent categroy document
                  final subcategoryparent = subcategory.reference.parent.parent;

               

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
                               '${index + 1}. ${data['sub-category']?.toString() ?? ''}',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: FutureBuilder(
                              future: subcategoryparent?.get(), 
                              builder: (context, categorySnapshot){
                                if (!categorySnapshot.hasData) {
                                    return const Text('Loading...');
                                  }
                                final categorydata = categorySnapshot.data?.data() ?? {};
                                  return Text(categorydata['category']?.toString() ?? 'unknow');
                              }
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
                                    .doc(subcategoryparent!.id)
                                    .collection("sub-category")
                                    .doc(subcategory.id)
                                    .delete();
                              },
                              icon: const Icon(Icons.delete, color: Colors.red),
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
