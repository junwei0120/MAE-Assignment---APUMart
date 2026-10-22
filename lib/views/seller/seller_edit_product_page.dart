// ignore_for_file: unused_local_variable, unused_element

import 'dart:io';
import 'dart:ui';

import 'package:apumart/widgets/fullscreen_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:apumart/widgets/toast.dart';

class SellerEditProductPage extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> product;

  const SellerEditProductPage({super.key, required this.product});

  @override
  State<SellerEditProductPage> createState() => _SellerEditProductPageState();
}

class _SellerEditProductPageState extends State<SellerEditProductPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _picker = ImagePicker();

  final _brandController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _attribute1Controller = TextEditingController();
  final _attribute2Controller = TextEditingController();

  final _attributeItemController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _offerPriceController = TextEditingController();
  final _stockController = TextEditingController();

  final List<String> _existingImageUrls = [];
  final List<File> _newImages = [];
  final List<Map<String, dynamic>> _attributeItems = [];

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _selectedSubCategoryId;
  String? _selectedSubCategoryName;

  bool _isSaving = false;

  bool get _isMounted => mounted;

  String get _productId => widget.product.id;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

    _loadProductData();
  }

  void _loadProductData() {
    final data = widget.product.data();

    _brandController.text = data['brand']?.toString() ?? '';
    _nameController.text = data['name']?.toString() ?? '';
    _descriptionController.text = data['description']?.toString() ?? '';

    _attribute1Controller.text = data['attribute1']?.toString() ?? '';
    _attribute2Controller.text = data['attribute2']?.toString() ?? '';

    _selectedCategoryId = data['categoryId']?.toString();
    _selectedCategoryName = data['categoryName']?.toString();

    _selectedSubCategoryId = data['subCategoryId']?.toString();
    _selectedSubCategoryName = data['subCategoryName']?.toString();

    final images = data['images'];

    if (images is List) {
      _existingImageUrls.addAll(images.whereType<String>());
    } else if (data['coverImage'] is String &&
        (data['coverImage'] as String).isNotEmpty) {
      _existingImageUrls.add(data['coverImage'] as String);
    }

    final savedAttributes = data['attributes'];

    if (savedAttributes is List) {
      for (final item in savedAttributes) {
        if (item is! Map) continue;

        final attribute = Map<String, dynamic>.from(item);

        _attributeItems.add({
          'attributeItem': attribute['attributeItem']?.toString() ?? '',
          'originalPrice':
              (attribute['originalPrice'] as num?)?.toDouble() ?? 0.0,
          'offerPrice': (attribute['offerPrice'] as num?)?.toDouble(),
          'stock': (attribute['stock'] as num?)?.toInt() ?? 0,
        });
      }
    }
  }

  // Select additional product images.
  Future<void> _pickImages() async {
    try {
      final remaining = 9 - _existingImageUrls.length - _newImages.length;

      if (remaining <= 0) {
        _showError('You can upload up to 9 images only.');
        return;
      }

      final pickedImages = await _picker.pickMultiImage(
        imageQuality: 90,
        limit: remaining,
      );

      if (!mounted || pickedImages.isEmpty) return;

      setState(() {
        _newImages.addAll(
          pickedImages.take(remaining).map((image) => File(image.path)),
        );
      });
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to select images: $e');
    }
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImageUrls.removeAt(index);
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
    });
  }

  // Add a product variation.
  void _addAttribute() {
    final item = _attributeItemController.text.trim();
    final originalPrice = double.tryParse(_originalPriceController.text.trim());

    final offerText = _offerPriceController.text.trim();
    final offerPrice = offerText.isEmpty ? null : double.tryParse(offerText);

    final stock = int.tryParse(_stockController.text.trim());

    if (item.isEmpty ||
        originalPrice == null ||
        originalPrice <= 0 ||
        stock == null ||
        stock < 0 ||
        (offerText.isNotEmpty &&
            (offerPrice == null ||
                offerPrice <= 0 ||
                offerPrice >= originalPrice))) {
      _showError('Please enter valid attribute, price and stock.');
      return;
    }

    setState(() {
      _attributeItems.add({
        'attributeItem': item,
        'originalPrice': originalPrice,
        'offerPrice': offerPrice,
        'stock': stock,
      });
    });

    _clearAttributeForm();
  }

  void _clearAttributeForm() {
    _attributeItemController.clear();
    _originalPriceController.clear();
    _offerPriceController.clear();
    _stockController.clear();
  }

  void _showError(String message) {
    Toast.showError(message, context, const Icon(Icons.error));
  }

  // Save changes to the existing Firestore document.
  Future<void> _save() async {
    if (_isSaving) return;

    final brand = _brandController.text.trim();
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();

    if (brand.isEmpty ||
        name.isEmpty ||
        description.isEmpty ||
        _selectedCategoryId == null ||
        _selectedSubCategoryId == null ||
        _existingImageUrls.isEmpty && _newImages.isEmpty ||
        _attributeItems.isEmpty) {
      _showError(
        'Please complete all required fields, add an image '
        'and add at least one attribute.',
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;


    if (user == null) {
      _showError('Please log in before editing your product.');
      return;
    }

    final originalData = widget.product.data();

    // Prevent a seller from editing another seller's product.
    if (originalData['sellerId'] != user.uid) {
      _showError('You cannot edit this product.');
      return;
    }


    setState(() => _isSaving = true);

    final cancelLoading = Toast.showLoadingToast(context);

    try {
      // Keep existing URLs and upload only new images.
      final imageUrls = List<String>.from(_existingImageUrls);

      for (int i = 0; i < _newImages.length; i++) {
        final file = _newImages[i];

        final extension = file.path.split('.').last.toLowerCase();

        final contentType = switch (extension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          'gif' => 'image/gif',
          _ => 'image/jpeg',
        };

        final imageRef = _storage.ref().child(
          'products/${user.uid}/$_productId/'
          'edit_${DateTime.now().microsecondsSinceEpoch}_$i.$extension',
        );

        final uploadTask = await imageRef.putFile(
          file,
          SettableMetadata(contentType: contentType),
        );

        imageUrls.add(await uploadTask.ref.getDownloadURL());
      }

      final attributes = _attributeItems.map((item) {
        return <String, dynamic>{
          'attributeItem': item['attributeItem'],
          'originalPrice': (item['originalPrice'] as num).toDouble(),
          'offerPrice': item['offerPrice'] == null
              ? null
              : (item['offerPrice'] as num).toDouble(),
          'stock': (item['stock'] as num).toInt(),
        };
      }).toList();

      final totalStock = attributes.fold<int>(
        0,
        (total, item) => total + (item['stock'] as int),
      );

      final prices = attributes.map<double>((item) {
        final offerPrice = item['offerPrice'] as double?;
        return offerPrice ?? item['originalPrice'] as double;
      }).toList();

      final minPrice = prices.reduce((a, b) => a < b ? a : b);

      final maxPrice = prices.reduce((a, b) => a > b ? a : b);

      final oldStatus = originalData['status'] == 'rejected';


      // Update only editable fields.
      // Existing status, sales and other fields are preserved.
      await _firestore.collection('products').doc(_productId).update({
        'brand': brand,
        'name': name,
        'description': description,
        'categoryId': _selectedCategoryId,
        'categoryName': _selectedCategoryName,
        'subCategoryId': _selectedSubCategoryId,
        'subCategoryName': _selectedSubCategoryName,
        'attribute1': _attribute1Controller.text.trim(),
        'attribute2': _attribute2Controller.text.trim(),
        'attributes': attributes,
        'images': imageUrls,
        'coverImage': imageUrls.first,
        'totalStock': totalStock,
        'minPrice': minPrice,
        'maxPrice': maxPrice,
        'isAvailable': totalStock > 0,
        'updatedAt': FieldValue.serverTimestamp(),
        'status' : oldStatus ? 'pending' : originalData['status'],
      });

      cancelLoading();

      if (!mounted) return;

      Toast.showSuccess(
        'Product updated successfully!',
        context,
        const Icon(Icons.check_circle),
      );

      Navigator.pop(context);
    } catch (e, stackTrace) {
      debugPrint('Update product error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _showError('Failed to update product. Please try again.');
    } finally {
      cancelLoading();

      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();

    _brandController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _attribute1Controller.dispose();
    _attribute2Controller.dispose();

    _attributeItemController.dispose();
    _originalPriceController.dispose();
    _offerPriceController.dispose();
    _stockController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        foregroundColor: theme.primary,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: const Text('Edit Product'),
        centerTitle: true,
        actions: [
          CupertinoButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const CupertinoActivityIndicator()
                : const Text('Update'),
          ),
        ],
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0.1),
                border: Border(
                  bottom: BorderSide(
                    color: theme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),


      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                labelColor: theme.primary,
                unselectedLabelColor: theme.onSurfaceVariant,
                indicatorColor: theme.primary,
                indicatorWeight: 3,
                dividerColor: theme.outlineVariant,
                tabs: const [
                  Tab(text: 'General'),
                  Tab(text: 'Category'),
                  Tab(text: 'Attribute Type'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildGeneral(),
                    _buildCategory(),
                    _buildAttributeType(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGeneral() {
    final theme = Theme.of(context).colorScheme;

    final totalImages = _existingImageUrls.length + _newImages.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.photo_library_outlined, color: theme.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Product Media',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text('$totalImages/9'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Manage product photos. The first image is the cover.',
                  style: TextStyle(color: theme.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    const columns = 3;

                    final itemSize =
                        (constraints.maxWidth - spacing * 2) / columns;

return Wrap(
  spacing: spacing,
  runSpacing: spacing,
  children: [
    ...List.generate(totalImages, (index) {
      final isExisting = index < _existingImageUrls.length;

      // Existing image: Firebase URL
      // New image: local file path
      final String imagePath = isExisting
          ? _existingImageUrls[index]
          : _newImages[index - _existingImageUrls.length].path;

      final int newImageIndex = index - _existingImageUrls.length;

      return _imageTile(
        size: itemSize,
        index: index,
        isCover: index == 0,
        onRemove: () {
          if (isExisting) {
            _removeExistingImage(index);
          } else {
            _removeNewImage(newImageIndex);
          }
        },
        child: InkWell(
          onTap: () {
            // Combine existing URLs and new local image paths
            final List<String> allImagePaths = [
              ..._existingImageUrls,
              ..._newImages.map((file) => file.path),
            ];

            Navigator.push(
              context,
              CupertinoPageRoute(
                builder: (_) => FullScreenView(
                  imagePath: allImagePaths,
                  initialIndex: index,
                ),
              ),
            );
          },
          child: Hero(
            tag: imagePath,
            child: isExisting
                ? Image.network(
                    imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.broken_image_outlined,
                    ),
                  )
                : Image.file(
                    File(imagePath),
                    fit: BoxFit.cover,
                  ),
          ),
        ),
      );
    }),

    if (totalImages < 9)
      SizedBox(
        width: itemSize,
        height: itemSize,
        child: InkWell(
          onTap: _pickImages,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.04),
              border: Border.all(
                color: theme.primary.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  color: theme.primary,
                  size: 30,
                ),
                const SizedBox(height: 6),
                Text(
                  'Add Image',
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
  ],
);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _card(
            child: Column(
              children: [
                TextField(
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: 'Product Brand',
                    hintText: 'Enter product brand',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    hintText: 'Enter product name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Product Description',
                    hintText: 'Describe your product',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Product Attribute 1 + 2',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _attribute1Controller,
                        decoration: const InputDecoration(
                          labelText: 'Attribute 1',
                          hintText: 'e.g. Storage',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _attribute2Controller,
                        decoration: const InputDecoration(
                          labelText: 'Attribute 2',
                          hintText: 'e.g. Color',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageTile({
    required double size,
    required int index,
    required Widget child,
    required VoidCallback onRemove,
    required bool isCover,
  }) {
    final theme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: child,
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Icon(Icons.close, color: Colors.white, size: 15),
                ),
              ),
            ),
          ),
          if (isCover)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.9),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                ),
                child: const Text(
                  'COVER',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategory() {
    final theme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore.collection('category').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Failed to load categories.');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              final categories = snapshot.data!.docs;

              // Keep the current selection even if the category
              // is no longer present in the category collection.
              final selectedExists = categories.any(
                (doc) => doc.id == _selectedCategoryId,
              );

              final categoryItems = categories.map((doc) {
                return DropdownMenuItem<String>(
                  value: doc.id,
                  child: Text(doc.data()['category']?.toString() ?? doc.id),
                );
              }).toList();

              if (_selectedCategoryId != null && !selectedExists) {
                categoryItems.insert(
                  0,
                  DropdownMenuItem<String>(
                    value: _selectedCategoryId,
                    child: Text(_selectedCategoryName ?? _selectedCategoryId!),
                  ),
                );
              }

              return DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                isExpanded: true,
                borderRadius: BorderRadius.circular(15),
                decoration: InputDecoration(
                  labelText: 'Category',
                  filled: true,
                  fillColor: theme.onPrimary,
                ),
                items: categoryItems,
                onChanged: (value) {
                  if (value == null) return;

                  final selectedDoc = categories.where(
                    (doc) => doc.id == value,
                  );

                  setState(() {
                    _selectedCategoryId = value;

                    _selectedCategoryName = selectedDoc.isNotEmpty
                        ? selectedDoc.first.data()['category']?.toString() ??
                              selectedDoc.first.id
                        : _selectedCategoryName;

                    _selectedSubCategoryId = null;
                    _selectedSubCategoryName = null;
                  });
                },
              );
            },
          ),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _selectedCategoryId == null
                ? null
                : _firestore
                      .collection('category')
                      .doc(_selectedCategoryId)
                      .collection('sub-category')
                      .snapshots(),
            builder: (context, snapshot) {
              if (_selectedCategoryId == null) {
                return InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Sub Category',
                    border: OutlineInputBorder(),
                  ),
                  child: const Text('Select a category first'),
                );
              }

              if (snapshot.hasError) {
                return const Text('Failed to load subcategories.');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              final subcategories = snapshot.data!.docs;

              final selectedExists = subcategories.any(
                (doc) => doc.id == _selectedSubCategoryId,
              );

              final subcategoryItems = subcategories.map((doc) {
                return DropdownMenuItem<String>(
                  value: doc.id,
                  child: Text(doc.data()['subcategory']?.toString() ?? doc.id),
                );
              }).toList();

              if (_selectedSubCategoryId != null && !selectedExists) {
                subcategoryItems.insert(
                  0,
                  DropdownMenuItem<String>(
                    value: _selectedSubCategoryId,
                    child: Text(
                      _selectedSubCategoryName ?? _selectedSubCategoryId!,
                    ),
                  ),
                );
              }

              return DropdownButtonFormField<String>(
                initialValue: _selectedSubCategoryId,
                isExpanded: true,
                borderRadius: BorderRadius.circular(15),
                decoration: InputDecoration(
                  labelText: 'Sub Category',
                  filled: true,
                  fillColor: theme.onPrimary,
                ),
                items: subcategoryItems,
                onChanged: (value) {
                  if (value == null) return;

                  final selectedDocs = subcategories.where(
                    (doc) => doc.id == value,
                  );

                  setState(() {
                    _selectedSubCategoryId = value;

                    _selectedSubCategoryName = selectedDocs.isNotEmpty
                        ? selectedDocs.first
                                  .data()['subcategory']
                                  ?.toString() ??
                              selectedDocs.first.id
                        : _selectedSubCategoryName;
                  });
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAttributeType() {
    final theme = Theme.of(context).colorScheme;

    Widget buildInput({
      required TextEditingController controller,
      required String label,
      String? hint,
      TextInputType? keyboardType,
    }) {
      return TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              children: [
                const Text(
                  'Edit Attribute Info',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                buildInput(
                  controller: _attributeItemController,
                  label: 'Attribute Item 1 + Item 2',
                  hint: 'e.g. 256GB + Pink',
                ),
                const SizedBox(height: 10),
                buildInput(
                  controller: _originalPriceController,
                  label: 'Original Price',
                  hint: 'RM 0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                buildInput(
                  controller: _offerPriceController,
                  label: 'Offer Price (optional)',
                  hint: 'RM 0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                buildInput(
                  controller: _stockController,
                  label: 'Stock',
                  hint: 'Enter quantity',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CupertinoButton.filled(
                      onPressed: _addAttribute,
                      child: const Text('Add'),
                    ),
                    const SizedBox(width: 20),
                    CupertinoButton.filled(
                      onPressed: _clearAttributeForm,
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _attributeItems.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No attributes added yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.primary),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _attributeItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _attributeItems[index];
                      final offerPrice = item['offerPrice'] as double?;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.onPrimary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['attributeItem'].toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: theme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Original: RM '
                                    '${(item['originalPrice'] as num).toStringAsFixed(2)}',
                                  ),
                                  Text(
                                    'Offer: ${offerPrice == null ? '-' : 'RM ${offerPrice.toStringAsFixed(2)}'}',
                                  ),
                                  Text('Stock: ${item['stock']}'),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _attributeItems.removeAt(index);
                                });
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit variation',
                              onPressed: () {
                                setState(() {
                                  _attributeItemController.text =
                                      item['attributeItem'].toString();
                                  _originalPriceController.text =
                                      (item['originalPrice'] as num).toString();
                                  _offerPriceController.text =
                                      offerPrice?.toString() ?? '';
                                  _stockController.text = item['stock']
                                      .toString();

                                  _attributeItems.removeAt(index);
                                });
                              },
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    final theme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.onPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
