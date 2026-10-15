import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final AuthService _auth = AuthService();

  static const _suggestedCategories = <String, String>{
    'books': 'Books',
    'electronics': 'Electronics',
    'fashion': 'Fashion',
    'food-drinks': 'Food & Drinks',
    'home-living': 'Home & Living',
    'beauty': 'Beauty',
    'sports': 'Sports',
    'stationery': 'Stationery',
  };

  Future<void> _addSuggestedCategories() async {
    try {
      final categoryCollection = _firestore.collection('category');
      final existingSnapshot = await categoryCollection.get();
      final existingNames = <String>{};
      final existingIds = <String>{};

      for (final document in existingSnapshot.docs) {
        existingIds.add(document.id);
        final name = document.data()['category']?.toString().trim();
        if (name != null && name.isNotEmpty) {
          existingNames.add(name.toLowerCase());
        }
      }

      final categoriesToAdd = _suggestedCategories.entries.where((entry) {
        return !existingIds.contains(entry.key) &&
            !existingNames.contains(entry.value.toLowerCase());
      }).toList();

      if (categoriesToAdd.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All suggested categories already exist'),
            ),
          );
        }
        return;
      }

      final batch = _firestore.batch();
      for (final entry in categoriesToAdd) {
        batch.set(categoryCollection.doc(entry.key), {'category': entry.value});
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ${categoriesToAdd.length} categories')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add categories: $error')),
        );
      }
    }
  }

  Future<void> _confirmAddSuggestedCategories() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add suggested categories?'),
        content: const Text(
          'This will add any missing categories: Books, Electronics, Fashion, '
          'Food & Drinks, Home & Living, Beauty, Sports, and Stationery. '
          'Existing categories will not be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add categories'),
          ),
        ],
      ),
    );

    if (confirmed == true) await _addSuggestedCategories();
  }

  Future<void> _approveApplication(Map<String, dynamic> application) async {
    final String uid = application['uid'];

    try {
      // 1. Create / update seller account
      await _firestore.collection('sellers').doc(uid).set({
        'uid': uid,
        'userName': application['userName'] ?? '',
        'email': application['email'] ?? '',
        'phone': application['phone'] ?? '',
        'shopName': application['shopName'] ?? '',
        'shopAddress': application['shopAddress'] ?? '',
        'shopDescription': application['shopDescription'] ?? '',
        'status': 'approved',
        'accountHealth': 'Excellent',
        'ratingAverage': 0.0,
        'followers': 0,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2. Update seller application
      await _firestore.collection('sellerApplications').doc(uid).update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
      });

      // 3. Update user role
      await _firestore.collection('users').doc(uid).set({
        'roles': FieldValue.arrayUnion(['seller']),
      }, SetOptions(merge: true));

      // 4. Create notification history
      await _createNotification(
        uid: uid,
        title: 'Seller Application Approved',
        body: 'Congratulations! Your seller application has been approved. You can now start selling.',
        type: 'seller_application_approved',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seller application approved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _rejectApplication(Map<String, dynamic> application) async {
    final String uid = application['uid'];

    try {
      // 1. Update application status
      await _firestore.collection('sellerApplications').doc(uid).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      // 2. Create notification
      await _createNotification(
        uid: uid,
        title: 'Seller Application Rejected',
        body: 'Your seller application has been rejected. Please check your application details and try again.',
        type: 'seller_application_rejected',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seller application rejected')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _createNotification({
    required String uid,
    required String title,
    required String body,
    required String type,
  }) async {
    await _firestore
        .collection('notification')
        .doc(uid)
        .collection("items")
        .add({
          'uid': uid,
          'title': title,
          'message': body,
          'type': type,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  void _showApplicationDetails(Map<String, dynamic> application) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Seller Application'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _info('Shop Name', application['shopName']),
                _info('Username', application['userName']),
                _info('Email', application['email']),
                _info('Phone', application['phone']),
                _info('Shop Address', application['shopAddress']),
                _info('Description', application['shopDescription']),
                _info('Status', application['status']),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
            if (application['status'] == 'pending')
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);

                  await _rejectApplication(application);
                },
                child: const Text(
                  'Reject',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            if (application['status'] == 'pending')
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);

                  await _approveApplication(application);
                },
                child: const Text('Approve'),
              ),
          ],
        );
      },
    );
  }

  Widget _info(String title, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          Text(value?.toString() ?? '-'),
        ],
      ),
    );
  }

  void _showComplaintDetails(String complaintId, Map<String, dynamic> data) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Customer Complaint'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _info('Issue type', data['category']),
              _info('From', data['userName']),
              _info('Email', data['email']),
              _info('User ID', data['userId']),
              _info('Complaint', data['message']),
              _info('Status', data['status']),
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
                try {
                  await _firestore
                      .collection('complaints')
                      .doc(complaintId)
                      .update({
                        'status': 'resolved',
                        'resolvedAt': FieldValue.serverTimestamp(),
                      });
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (error) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Could not update complaint: $error'),
                    ),
                  );
                }
              },
              child: const Text('Mark resolved'),
            ),
        ],
      ),
    );
  }

  Widget _buildSellerApplications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('sellerApplications')
          .orderBy('submittedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final applications = snapshot.data?.docs ?? [];
        if (applications.isEmpty) {
          return const Center(child: Text('No seller applications'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: applications.length,
          itemBuilder: (context, index) {
            final doc = applications[index];
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            final shopName = data['shopName']?.toString() ?? 'Unknown Shop';
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(shopName.substring(0, 1).toUpperCase()),
                ),
                title: Text(
                  shopName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(data['userName'] ?? data['email'] ?? ''),
                    const SizedBox(height: 4),
                    Text(
                      'Status: ${status.toString().toUpperCase()}',
                      style: TextStyle(
                        color: status == 'approved'
                            ? Colors.green
                            : status == 'rejected'
                            ? Colors.red
                            : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showApplicationDetails(data),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildComplaints() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('complaints')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load complaints: ${snapshot.error}'),
          );
        }

        final complaints = snapshot.data?.docs ?? [];
        if (complaints.isEmpty) {
          return const Center(child: Text('No customer complaints'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: complaints.length,
          itemBuilder: (context, index) {
            final complaint = complaints[index];
            final data = complaint.data();
            final status = data['status']?.toString() ?? 'open';
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(
                    status == 'resolved'
                        ? Icons.check
                        : Icons.report_problem_outlined,
                  ),
                ),
                title: Text(data['category']?.toString() ?? 'Complaint'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['userName']?.toString().isNotEmpty == true
                          ? data['userName'].toString()
                          : data['email']?.toString() ?? 'APUMart user',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data['message']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text('Status: ${status.toUpperCase()}'),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showComplaintDetails(complaint.id, data),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          actions: [
            IconButton(
              onPressed: _confirmAddSuggestedCategories,
              tooltip: 'Add suggested categories',
              icon: const Icon(Icons.category_outlined),
            ),
            TextButton(
              onPressed: () {
                _auth.logout();
                Navigator.pushReplacement(
                  context,
                  CupertinoPageRoute(builder: (_) => LoginPage()),
                );
              },
              child: const Text('Logout'),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Seller Applications'),
              Tab(text: 'Complaints'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildSellerApplications(), _buildComplaints()],
        ),
      ),
    );
  }
}
