// ignore_for_file: use_build_context_synchronously

import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:apumart/seller/model/user_apply_seller_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerApplicationPage extends StatefulWidget {
  final Map<String, dynamic> data;

  const SellerApplicationPage({super.key, required this.data});

  @override
  State<SellerApplicationPage> createState() => _SellerApplicationPageState();
}

class _SellerApplicationPageState extends State<SellerApplicationPage> {
  
  TextEditingController shopNController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();
  TextEditingController addressController = TextEditingController();

  final _firestore = FirebaseFirestore.instance;

  bool _initialized = false;

  String _originalEmail = '';

  Future<void> submit()async{
    final  currentName = shopNController.text.trim();
    final  currentEmail = emailController.text.trim();
    final  currentPhone = phoneController.text.trim();
    final  currentd = descriptionController.text.trim();
    final  currentAddress = addressController.text.trim();

    if (currentName.isEmpty ||
      currentEmail.isEmpty ||
      currentPhone.isEmpty ||
      currentd.isEmpty ||
      currentAddress.isEmpty) {
        
        Toast.showError("Please enter all information", context, Icon(Icons.error));
        return;
    }

    final cancel = Toast.showLoadingToast(context);

    try{

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      //create UserApplySellerModel object
      final UserApplySeller userApplySeller = UserApplySeller(
        uid: widget.data['uid'],
        userName :widget.data['userName'],
        email: currentEmail,
        phone: currentPhone,
        shopName: currentName,
        shopDescription: currentd,
        shopAddress: currentAddress,
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await _firestore
          .collection("sellerApplications")
          .doc(widget.data['uid'])
          .set(userApplySeller.toMap());

      // create buyer notification history
      await _firestore
            .collection("notification")
            .doc(widget.data['uid'])
            .collection("items")
            .add({
              'title': 'Seller Application Submitted',
              'message':
                  'Your seller application has been submitted successfully and is now under review.',
              'type': 'seller_application',
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            });

       // create admin notification history
       final adminSnapshot = await _firestore
                      .collection("users")
                      .where("roles", arrayContains: 'admin')
                      .get();
            for(final adminDoc in adminSnapshot.docs){
              await _firestore
                    .collection("notification")
                    .doc(adminDoc.id)
                    .collection("items")
                    .add({
                      'title': 'New Seller Application',
                      'message':
                          '${widget.data['userName']} has submitted a seller application for $currentName.',
                      'type': 'seller_application',
                      'isRead': false,
                      'createdAt': FieldValue.serverTimestamp(),
                      'applicationUid': widget.data['uid'],
                    });
            }

            
            if (!mounted) return;

      Toast.showSuccess("Submit Successfully", context, Icon(Icons.done));

       Navigator.pop(context);

    }catch(e){
      if (!mounted) return;
   
        Toast.showError("submit failed: $e", context, Icon(Icons.error));
    }finally{
      cancel();
    }


  }

  @override
  void initState() {
    super.initState();
       if(!_initialized){
          _originalEmail = widget.data['email'];

          emailController.text = _originalEmail;
          _initialized = true;
        }

  }

  @override
  void dispose(){
    super.dispose();
    shopNController.dispose();
    emailController.dispose();
    phoneController.dispose();
    descriptionController.dispose();
    addressController.dispose();
  }

  @override
  Widget build(BuildContext context) {

     
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        // backgroundColor: theme.surface,
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        centerTitle: true,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back_ios_new),
        ),
        title: SizedBox(
          height: 45,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/logo_horizontal.png', fit: BoxFit.contain),
          ),
        ),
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
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // first text--------------------------------------------------------------------------------------------------------------
                  Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 5),
                     child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text("Seller Application",style: TextStyle(fontSize: 20,fontWeight:FontWeight.bold,color: theme.primary),),
                         Text("Fill in your information to become a seller",style: TextStyle(fontSize: 14,fontWeight:FontWeight.w500,color: theme.primary),),
                       ],
                     ),
                   ),

                   const SizedBox(height: 20,),
                  
                  // second container--------------------------------------------------------------------------------------------------------------
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.onPrimary,
                        borderRadius: BorderRadius.circular(20),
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
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 10,
                        ),
                        child: Column(
                          children: [

                            // name textfield----
                            TextField(
                              controller: shopNController,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.person_outlined),
                                label: RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Full Name',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' *',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                hintText: 'Enter your seller name or shop name',
                              ),
                            ),
                            const SizedBox(height: 10,),

                            // email textfield-----
                            TextField(
                              readOnly: true,
                              controller: emailController,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.email_outlined),
                                label: RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Email Address',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10,),
                    
                            
                            // phone textfield----
                            TextField(
                              controller: phoneController,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.phone_android_outlined),
                                label: RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Phone Number',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' *',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                hintText: 'Enter your phone number',
                              ),
                            ),

                            const SizedBox(height: 10,),
                    
                            // description textfield----
                            TextField(
                              maxLines: 4,
                              textInputAction: TextInputAction.newline,
                              controller: descriptionController,
                              decoration: InputDecoration(
                                alignLabelWithHint: true,
                                label: RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Description',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' *',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                hintText: 'Reason for Application',
                              ),
                            ),

                            const SizedBox(height: 10,),

                            // Address textfield----
                            TextField(
                              maxLines: 4,
                              textInputAction: TextInputAction.newline,
                              controller: addressController,
                              decoration: InputDecoration(
                                alignLabelWithHint: true,
                                label: RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Address',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' *',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                hintText: 'Reason for Application',
                              ),
                            ),

                          ],
                        )
                      ),
                    ),
                  ),
                
                  const SizedBox(height: 20,),

                  // submit button
                  SizedBox(
                    height: 55,
                    width: double.infinity,
                      child: ElevatedButton(onPressed: submit, child: Text("Submit")),
                    ),
                
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
