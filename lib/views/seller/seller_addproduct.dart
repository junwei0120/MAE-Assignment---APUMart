// ignore_for_file: unused_field

import 'dart:io';
import 'dart:ui';

import 'package:apumart/widgets/toast.dart';
import 'package:apumart/widgets/fullscreen_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class AddProduct extends StatefulWidget {
  final Map<String, dynamic> selleralldata;
  const AddProduct({super.key, required this.selleralldata});

  @override
  State<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends State<AddProduct>
    with SingleTickerProviderStateMixin {
  late TabController _tabBarScrollController;

  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _attribute1Controller = TextEditingController();
  final TextEditingController _attribute2Controller = TextEditingController();

  final _attributeItemController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _offerPriceController = TextEditingController();
  final _stockController = TextEditingController();

  String? _selectedCategoryId;
  String? _selectedCategoryName;

  String? _selectedSubCategoryId;
  String? _selectedSubCategoryName;

  final _firestore =FirebaseFirestore.instance;

  final List<Map<String, dynamic>> _attributeItems = [];

  final ImagePicker _picker = ImagePicker();

  final List<File> _image = [];

  bool _isSaving = false;

  Future<void> _pickMedia() async {
    try {
      final remaining = 9 - _image.length;

      if (remaining <= 0) {
        Toast.showError(
          "You can upload to 9 images only",
          context,
          Icon(Icons.error),
        );
        return;
      }

      final List<XFile> pickedImages = await _picker.pickMultipleMedia(
        limit: remaining,
        imageQuality: 90,
      );

      if (!mounted || pickedImages.isEmpty) return;

      setState(() {
        _image.addAll(
          pickedImages.take(remaining).map((image) => File(image.path)),
        );
      });
    } catch (e) {
      if (!mounted) return;
      Toast.showError(
        "Failed to select images: $e",
        context,
        Icon(Icons.error),
      );
    }
  }


  Future<void> _save() async {
    if (_isSaving) return;

    // Validate required product information
    final brand = _brandController.text.trim();
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final attribute1 = _attribute1Controller.text.trim();
    final attribute2 = _attribute2Controller.text.trim();

    if (brand.isEmpty ||
        name.isEmpty ||
        description.isEmpty ||
        _selectedCategoryId == null ||
        _selectedSubCategoryId == null ||
        _image.isEmpty ||
        _attributeItems.isEmpty) {
      Toast.showError(
        'Please complete all required fields, add at least one image '
        'and add at least one attribute.',
        context,
        const Icon(Icons.error),
      );
      return;
    }

    // Check Firebase Authentication
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      Toast.showError(
        'Please log in before saving your product.',
        context,
        const Icon(Icons.error),
      );
      return;
    }

    setState(() => _isSaving = true);

    final cancel = Toast.showLoadingToast(context);

    try {
      final firestore = FirebaseFirestore.instance;
      final storage = FirebaseStorage.instance;

      // Create a product document ID first
      final productRef = firestore.collection('products').doc();
      final productId = productRef.id;
      
      final sellername = widget.selleralldata['shopName'];

      
      // Upload product images
      final List<String> imageUrls = [];

      for (int i = 0; i < _image.length; i++) {
        final file = _image[i];

        final imageRef = storage
            .ref()
            .child('products/${user.uid}/$productId/image_$i.jpg');

        final uploadTask = await imageRef.putFile(
          file,
          SettableMetadata(contentType: 'image/jpeg'),
        );

        final imageUrl = await uploadTask.ref.getDownloadURL();
        imageUrls.add(imageUrl);
      }

      // Convert attribute items to Firestore-compatible data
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

      // Calculate total stock and minimum price
      final totalStock = attributes.fold<int>(
        0,
        (total, item) => total + (item['stock'] as int),
      );

      final prices = attributes.map<double>((item) {
        final offerPrice = item['offerPrice'] as double?;
        return offerPrice ?? item['originalPrice'] as double;
      }).toList();

      final minPrice = prices.reduce(
        (a, b) => a < b ? a : b,
      );

      final maxPrice = prices.reduce(
        (a, b) => a > b ? a : b,
      );

      // Save product data to Firestore
      await productRef.set({
        'productId': productId,
        'sellerId': user.uid,
        'brand': brand,
        'name': name,
        'description': description,
        'shopName':sellername,

        'categoryId': _selectedCategoryId,
        'categoryName': _selectedCategoryName,
        'subCategoryId': _selectedSubCategoryId,
        'subCategoryName': _selectedSubCategoryName,

        'attribute1': attribute1,
        'attribute2': attribute2,
        'attributes': attributes,

        'images': imageUrls,
        'coverImage': imageUrls.first,

        'totalStock': totalStock,
        'sales': 0,
        'minPrice': minPrice,
        'maxPrice': maxPrice,

        'isAvailable': totalStock > 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'status': 'pending'
      });

      // await _firestore 


      cancel();

      if (!mounted) return;

      Toast.showSuccess(
        'Product saved successfully!',
        context,
        const Icon(Icons.check_circle),
      );

      Navigator.pop(context);
    } catch (e, stackTrace) {
      debugPrint('Save product error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      Toast.showError(
        'Failed to save product. Please try again.',
        context,
        const Icon(Icons.error),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        cancel();
      }
    }
  }


  void _add() {
    final att = _attributeItemController.text.trim();
    final ori = double.tryParse(_originalPriceController.text.trim());
    final offText = _offerPriceController.text.trim();
    final offPrice = offText.isEmpty ? null : double.tryParse(offText);
    final sto = int.tryParse(_stockController.text.trim());

    if (att.isEmpty || ori == null || ori <= 0 || sto == null) {
      Toast.showError(
        "Enter valid attribute, prices,and stock",
        context,
        Icon(Icons.error),
      );
      return;
    }

    if (offPrice != null && offPrice >= ori) {
      Toast.showError(
        "The offer price can not more than original price",
        context,
        Icon(Icons.error),
      );
      return;
    }

    setState(() {
      _attributeItems.add({
        'attributeItem': att,
        'originalPrice': ori,
        'offerPrice': offPrice,
        'stock': sto,
      });
    });
    _attributeItemController.clear();
    _originalPriceController.clear();
    _offerPriceController.clear();
    _stockController.clear();
  }

  void _clear() {
    _attributeItemController.clear();
    _originalPriceController.clear();
    _offerPriceController.clear();
    _stockController.clear();
  }

  @override
  void initState() {
    super.initState();

    _tabBarScrollController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabBarScrollController.dispose();
    _brandController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _attribute1Controller.dispose();
    _attribute2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back_ios_new),
        ),
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("New Product"),
        actions: [CupertinoButton(onPressed: _save, child: Text("Save"))],
        centerTitle: true,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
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
                controller: _tabBarScrollController,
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
                  controller: _tabBarScrollController,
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Media Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.outlineVariant.withValues(alpha: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      color: theme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Product Media',
                        style: TextStyle(
                          color: theme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${_image.length}/9',
                      style: TextStyle(
                        color: theme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                Text(
                  'Add product photos to attract more buyers.',
                  style: TextStyle(color: theme.onSurfaceVariant, fontSize: 13),
                ),

                const SizedBox(height: 18),

                // Image Grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    const columns = 3;

                    final itemSize =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;

                    List<String> imageStrings = _image
                        .map((file) => file.path)
                        .toList();

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        ...List.generate(_image.length, (index) {
                          return SizedBox(
                            width: itemSize,
                            height: itemSize,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          CupertinoPageRoute(
                                            builder: (_) => FullScreenView(
                                              imagePath: imageStrings,
                                              initialIndex: index,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Hero(
                                        tag: _image[index].path,

                                        child: Image.file(
                                          _image[index],
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Remove Image
                                Positioned(
                                  top: 5,
                                  right: 5,
                                  child: Material(
                                    color: Colors.black54,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () {
                                        setState(() {
                                          _image.removeAt(index);
                                        });
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(5),
                                        child: Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Cover Label
                                if (index == 0)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.primary.withValues(
                                          alpha: 0.9,
                                        ),
                                        borderRadius:
                                            const BorderRadius.vertical(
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
                        }),

                        // Add Image Button
                        if (_image.length < 9)
                          SizedBox(
                            width: itemSize,
                            height: itemSize,
                            child: Material(
                              color: theme.primary.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  _pickMedia();
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.primary.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 30,
                                        color: theme.primary,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Add Image',
                                        style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Hint
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: theme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Upload up to 9 images. The first image will be '
                        'used as your product cover.',
                        style: TextStyle(
                          color: theme.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // product information card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Brand
                TextField(
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: 'Product Brand',
                    hintText: 'Enter product brand',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                // Product Name
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    hintText: 'Enter product name',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                // Product Description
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

                // Product Attributes
                Text(
                  'Product Attribute 1 + 2',
                  style: TextStyle(
                    color: theme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
                          hintText: 'e.g. Storages',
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

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildCategory() {
    final theme = Theme.of(context).colorScheme;
    final firestore = FirebaseFirestore.instance;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Category dropdown
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: firestore.collection('category').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Failed to load categories');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              final categories = snapshot.data!.docs;

              return DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                borderRadius: BorderRadius.circular(15),
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: 'Category',
                  filled: true,
                  fillColor: theme.onPrimary,
                ),
                icon: const Icon(Icons.keyboard_arrow_down, size: 28),
                items: categories.map((doc) {
                  final data = doc.data();

                  return DropdownMenuItem<String>(
                    value: doc.id,
                    child: Text(data['category']?.toString() ?? doc.id),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  final selectedDoc = categories.firstWhere(
                    (doc) => doc.id == value,
                  );

                  setState(() {
                    _selectedCategoryId = selectedDoc.id;
                    _selectedCategoryName =
                        selectedDoc.data()['category']?.toString() ??
                        selectedDoc.id;

                    // Reset subcategory when category changes
                    _selectedSubCategoryId = null;
                    _selectedSubCategoryName = null;
                  });
                },
              );
            },
          ),

          const SizedBox(height: 20),

          // Subcategory dropdown
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _selectedCategoryId == null
                ? null
                : firestore
                      .collection('category')
                      .doc(_selectedCategoryId)
                      .collection('sub-category')
                      .snapshots(),
            builder: (context, snapshot) {
              if (_selectedCategoryId == null) {
                return InputDecorator(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: theme.onPrimary,
                  ),
                  child: const Row(
                    children: [
                      Expanded(child: Text('Sub Category')),
                      Icon(Icons.keyboard_arrow_down, size: 28),
                    ],
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Text('Failed to load subcategories');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              final subcategories = snapshot.data!.docs;

              return DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(15),
                initialValue: _selectedSubCategoryId,
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: 'Sub Category',
                  filled: true,
                  fillColor: theme.onPrimary,
                ),
                icon: const Icon(Icons.keyboard_arrow_down, size: 28),
                items: subcategories.map((doc) {
                  final data = doc.data();

                  return DropdownMenuItem<String>(
                    value: doc.id,
                    child: Text(data['subcategory']?.toString() ?? doc.id),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  final selectedDoc = subcategories.firstWhere(
                    (doc) => doc.id == value,
                  );

                  setState(() {
                    _selectedSubCategoryId = value;
                    _selectedSubCategoryName =
                        selectedDoc.data()['subcategory']?.toString() ??
                        selectedDoc.id;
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 650;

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

        Widget buildForm() {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                const Center(
                  child: Text(
                    "Add Attrubute Info",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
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
                    Align(
                      alignment: Alignment.center,
                      child: CupertinoButton.filled(
                        onPressed: () {
                          _add();
                        },
                        child: Text("Add"),
                      ),
                    ),
                    const SizedBox(width: 50),
                    Align(
                      alignment: Alignment.center,
                      child: CupertinoButton.filled(
                        onPressed: () {
                          _clear();
                        },
                        child: Text("Clear"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        Widget buildItems() {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _attributeItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        "No Attributes added yet",
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: theme.primary,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _attributeItems.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _attributeItems[index];
                      final offerPrice = item['offerPrice'];

                      final theme = Theme.of(context).colorScheme;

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
                                    item['attributeItem'] as String,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: theme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Original Price: RM '
                                    '${(item['originalPrice'] as double).toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: theme.primary,
                                    ),
                                  ),
                                  Text(
                                    'Offer: ${offerPrice == null ? '-' : 'RM ${(offerPrice as double).toStringAsFixed(2)}'}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: theme.primary,
                                    ),
                                  ),
                                  Text(
                                    'Stock: ${item['stock']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: theme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _attributeItems.removeAt(index);
                                });
                              },
                              icon: Icon(Icons.delete, color: Colors.red),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // set horizontal
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: buildForm()),
                    const SizedBox(width: 16),
                    Expanded(child: buildItems()),
                  ],
                )
              else ...[
                buildForm(),
                const SizedBox(height: 16),
                buildItems(),
              ],
            ],
          ),
        );
      },
    );
  }
}
