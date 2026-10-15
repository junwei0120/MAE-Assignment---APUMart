import 'package:apumart/seller/screen/seller_shop_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ChatSearchUserPage extends StatefulWidget {
  const ChatSearchUserPage({super.key});

  @override
  State<ChatSearchUserPage> createState() => _ChatSearchUserPageState();
}

class _ChatSearchUserPageState extends State<ChatSearchUserPage> {
  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  bool _isSearching = false;

  String _searchText = '';

  Stream<QuerySnapshot<Map<String, dynamic>>> get _sellerStream {
    return FirebaseFirestore.instance
        .collection("sellers")
        .where("status", isEqualTo: 'approved')
        .snapshots();
  }

  @override
  void initState() {
    super.initState();

    _searchFocusNode.addListener(() {
      setState(() {
        _isSearching = _searchFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _cancelSearch() {
    _searchController.clear();

    _searchFocusNode.unfocus();

    setState(() {
      _isSearching = false;
      _searchText = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    return Scaffold(
      body: StreamBuilder(
        stream: _sellerStream,
        builder: (context, sellerSnapshot) {
          if (sellerSnapshot.connectionState == ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (sellerSnapshot.hasError) {
            return Center(child: Text("Error: ${sellerSnapshot.error}"));
          }

          if (!sellerSnapshot.hasData) {
            return const Center(child: Text("No Product"));
          }

          final sellers = sellerSnapshot.data?.docs ?? [];

          final currentUserId = FirebaseAuth.instance.currentUser?.uid;

          final filteredSellers = sellers.where((data) {
            final seller = data.data();

            if (data.id == currentUserId) {
              return false;
            }

            final userName = (seller['userName'] ?? '')
                .toString()
                .toLowerCase();

            final email = (seller['email'] ?? '').toString().toLowerCase();

            final shopName = (seller['shopName'] ?? '')
                .toString()
                .toLowerCase();

            return userName.contains(_searchText) ||
                email.contains(_searchText) ||
                shopName.contains(_searchText);
          }).toList();

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        "New Chat",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.primary, fontSize: 20),
                      ),
                      Spacer(),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close_rounded, size: 25),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: CupertinoSearchTextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          placeholder: "Name, gmail, shop name",
                          onChanged: (value) {
                            setState(() {
                              _searchText = value.trim().toLowerCase();
                            });
                          },
                        ),
                      ),

                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) {
                          return SizeTransition(
                            sizeFactor: animation,
                            axis: Axis.horizontal,
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          );
                        },
                        child: _isSearching
                            ? Padding(
                                key: const ValueKey("cancel"),
                                padding: const EdgeInsets.only(left: 8),
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: _cancelSearch,
                                  child: const Text("Cancel"),
                                ),
                              )
                            : const SizedBox(key: ValueKey("empty")),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Expanded(
                    child: _searchText.isEmpty
                        ? const Center(
                            child: Text(
                              "Search for a seller",
                              style: TextStyle(fontSize: 18),
                            ),
                          )
                        : filteredSellers.isEmpty
                        ? const Center(
                            child: Text(
                              "No seller found",
                              style: TextStyle(fontSize: 18),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredSellers.length,
                            itemBuilder: (context, index) {
                              final seller = filteredSellers[index].data();

                              final profileImage = seller['profileImage'];

                              String? imageUrl;

                              if (profileImage is Map) {
                                imageUrl = profileImage['url']?.toString();
                              }

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),

                                leading: CircleAvatar(
                                  radius: 25,

                                  backgroundImage:
                                      imageUrl != null && imageUrl.isNotEmpty
                                      ? NetworkImage(imageUrl)
                                      : null,

                                  child: imageUrl == null || imageUrl.isEmpty
                                      ? const Icon(Icons.person, size: 28)
                                      : null,
                                ),

                                title: Text(
                                  seller['shopName'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),

                                subtitle: Text(
                                  seller['userName'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),

                                onTap: () {
                                  final sellerUid = seller['uid'];
                                  // final userName = seller['shopName'];

                                  Navigator.pop(context);

                                  Navigator.push(
                                    context,
                                    CupertinoPageRoute(
                                      builder: (_) => SellerShopPage(
                                        sellerId: sellerUid,
                                        
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
