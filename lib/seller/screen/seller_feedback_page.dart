// ignore_for_file: use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerFeedbackPage extends StatefulWidget {
  const SellerFeedbackPage({super.key});

  @override
  State<SellerFeedbackPage> createState() => _SellerFeedbackPageState();
}

class _SellerFeedbackPageState extends State<SellerFeedbackPage> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _feedbackQuery;

  final TextEditingController tController = TextEditingController();
  final TextEditingController dController = TextEditingController();

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

  String selected = 'submit';

  bool isSubmited = false;

  Future<void> _submit() async {
    final type = tController.text;
    final des = dController.text;

      if (type.isEmpty || des.isEmpty) {
        return;
      }

    final cancel = Toast.showLoadingToast(context);

    try {
      final user = FirebaseAuth.instance.currentUser;

      final userSnapshot = await _firestore
          .collection("sellers")
          .doc(user!.uid)
          .get();

      if (!userSnapshot.exists) return;

      final data = userSnapshot.data() ?? {};

      final currentuser = FirebaseAuth.instance.currentUser;

        final feedbackRef = 

      await _firestore.collection("feedback").add({
        'uid': currentuser!.uid,
        'feedbackType': type,
        'feedbackDes': des,
        'createdAt': FieldValue.serverTimestamp(),
        'sellerName': data['shopName'],
      });

      // create admin notification
      final adminSnapshot = await _firestore
          .collection('users')
          .where('roles', arrayContains: 'admin')
          .get();

      for (final adminDoc in adminSnapshot.docs) {
        await _firestore
            .collection('notification')
            .doc(adminDoc.id)
            .collection('items')
            .add({
              'title': 'New Seller Feedback',
              'message':
                  '${data['userName']} has submitted a seller(${data['shopName']}) feedback.',
              'type': 'feedback',
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
              'feedbackid': feedbackRef.id,
              'feedbackUid': data['uid'],
            });
      }

      // create own notification
      final notificationUser = FirebaseAuth.instance.currentUser;

      await _firestore
          .collection("notification")
          .doc(notificationUser!.uid)
          .collection("items")
          .add({
            'title': 'Submitted Feedback',
            'message': 'You have submitted feedback and is now under review',
            'isRead': false,
            'type': 'feedback',
            'feedbackid': feedbackRef.id,
            'createdAt': FieldValue.serverTimestamp(),
          });

              tController.clear();
              dController.clear();

              _checkForm();

      Toast.showSuccess("Submit Successfully", context, Icon(Icons.done));

      cancel();
    } catch (e) {
      if (!mounted) return;
      Toast.showError("Submit failed: $e", context, Icon(Icons.error_outline));
    }
  }

  void _checkForm() {
    setState(() {
      isSubmited =
          tController.text.trim().isNotEmpty &&
          dController.text.trim().isNotEmpty;
    });
  }

  @override
  void initState() {
    super.initState();

    _feedbackQuery = _firestore
        .collection("feedback")
        .where('uid', isEqualTo: user!.uid)
        .snapshots();
  }

  @override
  void dispose() {
    super.dispose();
    tController.dispose();
    dController.dispose();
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
        title: Text("Feedback"),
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

      body: StreamBuilder(
        stream: _feedbackQuery,
        builder: (context, feedbackSnapshot) {
          if (feedbackSnapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 110,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (feedbackSnapshot.hasError) {
            return const SizedBox(
              height: 110,
              child: Center(child: Text('Unable to load seller status')),
            );
          }

          //List<QueryDocumentSnapshot<Map<String, dynamic>>>
          final data = feedbackSnapshot.data?.docs ?? [];

          final feedbackLength = data.length;

          // convert to QueryDocumentSnapshot<Map<String, dynamic>>
          // final doc = data[0];

          // DocumentSnapshot<Map<String, dynamic>>
          // ignore: unused_local_variable
          // final feedbackdata = doc.data();

          return SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<String>(
                      groupValue: selected,

                      children: {
                        'submit': Text(
                          "Submit",
                          style: TextStyle(color: theme.secondary),
                        ),
                        'record': Text(
                          "Record ($feedbackLength)",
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

                  Expanded(child: _buildSeletedPage(data)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // seleted
  Widget _buildSeletedPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> feedbackdata,
  ) {
    switch (selected) {
      case 'submit':
        return _buildSumbitPage();

      case 'record':
        return _buildRecordPage(feedbackdata);

      default:
        return Container();
    }
  }

  // submit page
  Widget _buildSumbitPage() {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child:
              // first container--------------------------
              Container(
                decoration: BoxDecoration(
                  color: theme.onPrimary,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.15),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withValues(alpha: 0.12),
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 5,
                        ),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'Feedback Type? ',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 15,
                                ),
                              ),
                              const TextSpan(
                                text: '*',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: TextField(
                          onChanged: (_) {
                            _checkForm();
                          },
                          controller: tController,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 5,
                        ),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'What problem are you encountring? ',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 15,
                                ),
                              ),
                              const TextSpan(
                                text: '*',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: TextField(
                          onChanged: (value) async{
                            _checkForm();         
                          },
                          controller: dController,
                          maxLength: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.onPrimary,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black12.withValues(alpha: 0.12),
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoButton.tinted(
              onPressed: isSubmited ? _submit : null,
              child: Text("Submit"),
            ),
          ),
        ),
      ),
    );
  }

  // record page
  Widget _buildRecordPage(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> feedbackdata,
  ) {
    final theme = Theme.of(context).colorScheme;


    return ListView.builder(
      itemCount: feedbackdata.length,
      itemBuilder: (context, index) {
        final data = feedbackdata[index];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Container(
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: Offset(0, 2),
                ),
              ],
            ),
           child: ListTile(
              title: Text(
                "Feedback Title: ${data['feedbackType'] ?? ''}",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.primary
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  data['feedbackDes'] ?? '',style: TextStyle(
                  
                  color: theme.primary
                ),
                ),
              ),
              trailing: Padding(
              padding: const EdgeInsets.only(right: 0),
              child: IconButton(
                onPressed: ()async {
                  await _firestore
                      .collection('feedback')
                      .doc(data.id)
                      .delete();

                      final cu = FirebaseAuth.instance.currentUser;

              final notificationSnapshot = await _firestore
                    .collection("notification")
                    .doc(cu!.uid)
                    .collection("items")
                    .where("feedbackid", isEqualTo: data.id)
                    .get();
                    
                  for (final notificationDoc
                        in notificationSnapshot.docs) {
                      await notificationDoc.reference.delete();
                    }
                  },
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}
