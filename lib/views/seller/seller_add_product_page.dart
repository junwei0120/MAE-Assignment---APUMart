// ignore_for_file: use_build_context_synchronously

import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/seller/seller_addproduct.dart';
import 'package:apumart/views/seller/seller_edit_product_page.dart';
import 'package:apumart/views/seller/seller_search_product_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SAddproductPage extends StatefulWidget {
  const SAddproductPage({super.key});

  @override
  State<SAddproductPage> createState() => _SAddproductPageState();
}

class _SAddproductPageState extends State<SAddproductPage> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _productQuery;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>>? _sellerDocument;

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

  String selected = 'live';


  Future<void>_deleteProduct(QueryDocumentSnapshot<Map<String, dynamic>> productdata)async{
    
    try{
      final data = productdata.data();
      final List<dynamic> imageUrls = data['images'] ?? [];

      for(final imageUrl in imageUrls){
        if(imageUrl is String && imageUrl.isNotEmpty){
          try{
            await FirebaseStorage.instance.refFromURL(imageUrl).delete();
          }catch(e){
            debugPrint('Failed to delete image: $imageUrl, error: $e');
          }
        }
      }

      await _firestore
            .collection("products")
            .doc(productdata.id)
            .delete();
        

        if (!context.mounted) return;
        Navigator.pop(context);
        Toast.showSuccess('Product deleted successfully', context, Icon(Icons.done));
    }catch(e){
         if (!context.mounted) return;
          Toast.showError('Failed to delete product: $e', context, Icon(Icons.error));

    }
  }

  Future<void> _confirmPage(QueryDocumentSnapshot<Map<String, dynamic>>productdata) async {
    await showCupertinoDialog(
      context: context,
      builder: (context) {
        return AlertDialog.adaptive(
          title: const Text("Confirm Delete?"),
          content: const Text(
            "Are you sure want to delete this product?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            TextButton(onPressed: (){
              _deleteProduct(productdata);
            }, child: const Text("Yes")),
          ],
        );
      },
    );
  }


  

  

  @override
  void initState() {
    super.initState();
    if (user != null) {
      _productQuery = _firestore
          .collection('products')
          .where('sellerId', isEqualTo: user!.uid)
          .snapshots();
    } else {
      _productQuery = null;
    }

    if (user != null) {
      _sellerDocument = _firestore
          .collection('sellers')
         .doc(user!.uid)
          .snapshots();
    } else {
      _sellerDocument = null;
    }
  }

  

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    return Scaffold(
      body: user == null
          ? const Center(child: Text("Please log in to manage your product"))
          : StreamBuilder(
              stream: _productQuery,
              builder: (context, productSnapshot) {
                if (productSnapshot.hasError) {
                  return const Center(child: Text("Unable to load products"));
                }

                if (productSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const SizedBox(
                    height: 110,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!productSnapshot.hasData) {
                  return const Center(child: Text("Unable to load products"));
                }
                final producs = productSnapshot.data!.docs;

                final liveCount = producs
                    .where((doc) => doc.data()['status'] == 'approved')
                    .length;

                final pendingCount = producs
                    .where((doc) => doc.data()['status'] == 'pending')
                    .length;

                final rejectCount = producs
                    .where((doc) => doc.data()['status'] == 'rejected')
                    .length;

                return GestureDetector(
                    onTap: () => FocusScope.of(context).unfocus(),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 5),
                            Expanded(
                              child: CupertinoSlidingSegmentedControl<String>(
                                groupValue: selected,

                                children: {
                                  'live': Text(
                                    "Live ($liveCount)",
                                    style: TextStyle(color: theme.secondary),
                                  ),
                                  'pending': Text(
                                    "Pending ($pendingCount)",
                                    style: TextStyle(color: theme.secondary),
                                  ),
                                  'reject': Text(
                                    "Reject ($rejectCount)",
                                    style: TextStyle(color: theme.secondary),
                                  ),
                                },
                                onValueChanged: (value) {
                                  if (value == null) {
                                    return;
                                  }
                                  setState(() {
                                    selected = value;
                                  });
                                },
                              ),
                            ),

                            IconButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  CupertinoPageRoute(
                                    builder: (_) => SellerSearchProductPage(sellerId: user!.uid,),
                                  ),
                                );
                              },
                              icon: Icon(Icons.search_outlined, size: 35),
                            ),
                          ],
                        ),

                        Expanded(child: _buildSeletedPage(producs)),
                      ],
                    ),
                  );
                
              },
            ),
            

      floatingActionButton: StreamBuilder(
        stream: _sellerDocument,
        builder: (context, snapshot) {
          final sellerdata = snapshot.data?.data() ?? {};

          return Padding(
          padding: const EdgeInsets.only(bottom: 90),
          child: FloatingActionButton.extended(
            onPressed: () {
              
              Navigator.push(
                context,
                CupertinoPageRoute(builder: (context) => AddProduct(selleralldata: sellerdata,)),
              );
            },
            label: const Text("New Product"),
          ),
        );
        },
      ),
    );
  }

  Widget _buildSeletedPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> producsdata,
  ) {
    switch (selected) {
      case 'live':
        return _buildLivePage(producsdata);

      case 'pending':
        return _buildPendingPage(producsdata);

      case 'reject':
        return _buildRejectPage(producsdata);

      default:
        return Container();
    }
  }

  // live page
  Widget _buildLivePage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> producsdata,
  ) {
    final theme = Theme.of(context).colorScheme;

    final approveproduct = producsdata.where(
      (doc) => doc.data()['status'] == 'approved',
    ).toList();

    if (approveproduct.isEmpty) {
      return const Center(
        child: Text("Please add your first product or under review by admin"),
      );
    }
    return ListView.builder(
      itemCount: approveproduct.length,
      itemBuilder: (context, index) {
        final productdata = approveproduct[index];

        final data = productdata.data();

        final name = data['name']?.toString() ?? 'Product Name';
        final imageUrl = data['coverImage']?.toString() ?? '';
        final minPrice = (data['minPrice'] as num?)?.toDouble() ?? 0.0;
        final maxPrice = (data['maxPrice'] as num?)?.toDouble() ?? minPrice;
        final stock = (data['totalStock'] as num?)?.toInt() ?? 0;
        final sales = (data['sales'] as num?)?.toInt() ?? 0;

        final priceText = minPrice == maxPrice
            ? 'RM ${minPrice.toStringAsFixed(2)}'
            : 'RM ${minPrice.toStringAsFixed(2)} - '
                  'RM ${maxPrice.toStringAsFixed(2)}';

        return Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: SizedBox(
                        width: 55,
                        height: 55,
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                              memCacheWidth: 350,
                              memCacheHeight: 350,
                                fit: BoxFit.cover,
                                imageUrl: imageUrl,
                              )
                            : const Icon(Icons.image_outlined, size: 35),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            priceText,
                            style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('Stock ($stock)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                              const SizedBox(width: 16),
                              Text('Sales ($sales)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                             Navigator.push(context, 
                            CupertinoPageRoute(builder: (_)=>
                            SellerEditProductPage(product: productdata,)));
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Edit',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                     Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                           _confirmPage(productdata);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Delete',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // pending page
  Widget _buildPendingPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> producsdata,
  ) {
    final theme = Theme.of(context).colorScheme;

    final pendingproduct = producsdata.where(
      (doc) => doc.data()['status'] == 'pending',
    ).toList();

    if (pendingproduct.isEmpty) {
      return const Center(child: Text("No product is pending! Please add~"));
    }

    return ListView.builder(
      itemCount: pendingproduct.length,
      itemBuilder: (context, index) {
        final productdata = pendingproduct[index];

        final data = productdata.data();


        final name = data['name']?.toString() ?? 'Product Name';
        final imageUrl = data['coverImage']?.toString() ?? '';
        final minPrice = (data['minPrice'] as num?)?.toDouble() ?? 0.0;
        final maxPrice = (data['maxPrice'] as num?)?.toDouble() ?? minPrice;
        final stock = (data['totalStock'] as num?)?.toInt() ?? 0;
        final sales = (data['sales'] as num?)?.toInt() ?? 0;

        final priceText = minPrice == maxPrice
            ? 'RM ${minPrice.toStringAsFixed(2)}'
            : 'RM ${minPrice.toStringAsFixed(2)} - '
                  'RM ${maxPrice.toStringAsFixed(2)}';

        return Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: SizedBox(
                        width: 55,
                        height: 55,
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                              memCacheWidth: 350,
                              memCacheHeight: 350,
                                fit: BoxFit.cover,
                                imageUrl: imageUrl,
                              )
                            : const Icon(Icons.image_outlined, size: 35),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            priceText,
                            style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('Stock ($stock)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                              const SizedBox(width: 16),
                              Text('Sales ($sales)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.push(context, 
                            CupertinoPageRoute(builder: (_)=>
                            SellerEditProductPage(product: productdata,)));
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Edit',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                     Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                           _confirmPage(productdata);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Delete',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // reject page
  Widget _buildRejectPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> producsdata,
  ) {
    final theme = Theme.of(context).colorScheme;

    final rejectproduct = producsdata.where(
      (doc) => doc.data()['status'] == 'rejected',
    ).toList();

    if (rejectproduct.isEmpty) {
      return const Center(child: Text("No product rejected!"));
    }

    return ListView.builder(
      itemCount: rejectproduct.length,
      itemBuilder: (context, index) {
        final productdata = rejectproduct[index];

        final data = productdata.data();

        final name = data['name']?.toString() ?? 'Product Name';
        final imageUrl = data['coverImage']?.toString() ?? '';
        final minPrice = (data['minPrice'] as num?)?.toDouble() ?? 0.0;
        final maxPrice = (data['maxPrice'] as num?)?.toDouble() ?? minPrice;
        final stock = (data['totalStock'] as num?)?.toInt() ?? 0;
        final sales = (data['sales'] as num?)?.toInt() ?? 0;

        final priceText = minPrice == maxPrice
            ? 'RM ${minPrice.toStringAsFixed(2)}'
            : 'RM ${minPrice.toStringAsFixed(2)} - '
                  'RM ${maxPrice.toStringAsFixed(2)}';

        return Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: SizedBox(
                        width: 55,
                        height: 55,
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                              memCacheWidth: 350,
                              memCacheHeight: 350,
                                fit: BoxFit.cover,
                                imageUrl: imageUrl,
                              )
                            : const Icon(Icons.image_outlined, size: 35),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            priceText,
                            style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('Stock ($stock)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                              const SizedBox(width: 16),
                              Text('Sales ($sales)',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                             Navigator.push(context, 
                            CupertinoPageRoute(builder: (_)=>
                            SellerEditProductPage(product: productdata)));
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Resubmit',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                     Expanded(
                      child: SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: () {
                           _confirmPage(productdata);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.surfaceContainerHighest,
                            foregroundColor: theme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('Delete',style: TextStyle(
                            color: theme.primary,
                            fontSize: 14,
                          ),),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
