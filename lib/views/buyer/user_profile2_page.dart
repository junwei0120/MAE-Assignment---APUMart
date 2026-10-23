// ignore_for_file: avoid_print, use_build_context_synchronously, avoid_unnecessary_containers

import 'dart:io';
import 'dart:ui';
import 'package:apumart/widgets/toast.dart';
import 'package:apumart/views/shared/change_password_page.dart';
import 'package:apumart/views/shared/address_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class UProfile2Page extends StatefulWidget {
  const UProfile2Page({super.key});

  @override
  State<UProfile2Page> createState() => _UProfile2PageState();
}

class _UProfile2PageState extends State<UProfile2Page> {

  final User? user = FirebaseAuth.instance.currentUser;

  final _firestore = FirebaseFirestore.instance;

  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController nController = TextEditingController();
  final TextEditingController eController = TextEditingController();
  final TextEditingController pController = TextEditingController();
  final TextEditingController dController = TextEditingController();
  final TextEditingController aController = TextEditingController();

  bool _initialized = false;

  String _originalName = '';
  String _originalEmail = '';
  String _originalPhone = '';
  String _originalDate = '';
  String _originalAddress = '';

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userDocumentStream;
  // late final Stream<QuerySnapshot<Map<String, dynamic>>> _userQueryStream;

  // deleteImage
  Future<void> _deleteProfilePicture(Map<String, dynamic> data) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return;

    final profileImage = data["profileImage"];

    if (profileImage == null) return;

    final cancel = Toast.showLoadingToast(context);

    try {
      final imageUrl = profileImage["url"];

      if (imageUrl != null && imageUrl.toString().isNotEmpty) {
        try {
          await FirebaseStorage.instance.refFromURL(imageUrl).delete();
        } catch (e) {
          debugPrint("Storage delete failed: $e");
        }
      }

      await FirebaseFirestore.instance
          .collection("users")
          .doc(currentUser.uid)
          .update({"profileImage": FieldValue.delete()});

      Toast.showSuccess("Profile picture removed", context, Icon(Icons.done));
    } catch (e) {
      debugPrint("Delete profile error: $e");
    }finally{
      cancel();
    }
  }

  // open camera
  Future<void> _changeProfileCamera() async {
    try {
      // choose camera
      final XFile? pickCamera = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 30,
      );

      if (pickCamera == null) {
        Toast.showError("cancel", context, Icon(Icons.error_outline));
        return;
      }

      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickCamera.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: Theme.of(context).colorScheme.surface,
            toolbarWidgetColor: Theme.of(context).colorScheme.primary,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.circle,
          ),

          IOSUiSettings(
            title: 'Crop Profile Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            cropStyle: CropStyle.circle,
          ),
        ],
      );

      if (croppedFile == null) {
        return;
      }

      //upload to firebase storage
      await _uploadProfileImage(File(croppedFile.path));
    } catch (e) {
      debugPrint("Take camera profile image error: $e");
    }
  }

  // open image picker
  Future<void> _changeProfileImage() async {
    try {
      // choose image
      final XFile? pickImage = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 30,
      );

      if (pickImage == null) {
        Toast.showError("cancel", context, Icon(Icons.error_outline));
        return;
      }

      // if no croppedFile need to convert from XFile to File
      // final File imagePicked = File(pickImage.path);

      //crop image
      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickImage.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: Theme.of(context).colorScheme.surface,
            toolbarWidgetColor: Theme.of(context).colorScheme.primary,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.circle,
          ),

          IOSUiSettings(
            title: 'Crop Profile Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            cropStyle: CropStyle.circle,
          ),
        ],
      );

      if (croppedFile == null) {
        return;
      }

      //upload to firebase storage
      await _uploadProfileImage(File(croppedFile.path));
    } catch (e) {
      debugPrint("Change profile image error: $e");
    }
  }

  // upload to firestore and firebase storage
  Future<void> _uploadProfileImage(File imageFile) async {
    final cancel = Toast.showLoadingToast(context);

    try {
      if (user == null) return;

      final uid = user!.uid;

      const fileName = "profile.jpg";

      // storage path
      final storageRef = FirebaseStorage.instance
          .ref()
          .child("profileImage")
          .child(uid)
          .child(fileName);

      // then upload storage
      await storageRef.putFile(imageFile);

      // get dowloadurl
      final downloadUrl = await storageRef.getDownloadURL();

      //update to firestore
      await _firestore
        .collection("users")
        .doc(uid)
        .update({
          'profileImage': {
            'url': downloadUrl,
            'path': 'profileImage/$uid/profile.jpg',
          },
        });

      cancel();

      if (!mounted) return;
    } catch (e) {
      print("upload failed: $e");
    }
  }

  //show bottom sheet
  Future<void> _showBottomSheet(Map<String, dynamic> data) async {
    final profileImage = data['profileImage'];

    final hasProfileImage = profileImage != null && profileImage['url'] != null;

    await showModalBottomSheet(
      backgroundColor: Colors.transparent,
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final theme = Theme.of(context).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: theme.surface.withValues(alpha: 0.9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: theme.outline.withValues(alpha: 0.12)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 2,
                    decoration: BoxDecoration(
                      color: theme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    "Profile Picture",
                    style: TextStyle(
                      fontSize: 18,
                      color: theme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  // choose gallery
                  _profieImageOtionTitle(
                    icon: Icons.photo_library_outlined,
                    title: 'Choose from Gallery',
                    onTap: () {
                      Navigator.pop(context);
                      _changeProfileImage();
                    },
                  ),

                  // choose camera
                  _profieImageOtionTitle(
                    icon: Icons.camera_alt_outlined,
                    title: 'Take a Photo',
                    onTap: () {
                      Navigator.pop(context);
                      _changeProfileCamera();
                    },
                  ),

                  // choose delete
                  if (hasProfileImage)
                    _profieImageOtionTitle(
                      icon: Icons.delete_outline_rounded,
                      title: "Remove Picture",
                      onTap: () async {
                        Navigator.pop(context);
                        await _deleteProfilePicture(data);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  
  // update information
  Future<void> _update()async{
    final currenctuser = FirebaseAuth.instance.currentUser;

    final  currentName = nController.text.trim();
    final  currentEmail = eController.text.trim();
    final  currentPhone = pController.text.trim();
    final  currentDate = dController.text.trim();
    final  currentAddress = aController.text.trim();

    if (currentName.isEmpty ||
      currentEmail.isEmpty ||
      currentPhone.isEmpty ||
      currentDate.isEmpty ||
      currentAddress.isEmpty) {
        
        Toast.showError("Please enter all information", context, Icon(Icons.error));
        return;
    }

    if(currentName == _originalName &&
       currentEmail == _originalEmail &&
       currentPhone == _originalPhone &&
       currentDate == _originalDate &&
       currentAddress == _originalAddress){
        Toast.showError("Nothing changed", context, Icon(Icons.error));
        return;
       }
       final cancel = Toast.showLoadingToast(context);
    try{
      if(currentPhone == 'Please set' ||
          currentDate == 'Please set' ||
          currentAddress == 'Please set')
          {
            Toast.showError("Please set miss information", context, Icon(Icons.error));
            return;
          }else{
            
            await _firestore
                  .collection("users")
                  .doc(currenctuser!.uid)
                  .update({
                    'name': currentName,
                    'email': currentEmail,
                    'phone': currentPhone,
                    'dateofbirth': currentDate,
                    'address': currentAddress,
                  });
                  Toast.showSuccess("Update Success", context, Icon(Icons.done));

                  // Update our original values
                  _originalName = currentName;
                  _originalEmail = currentEmail;
                  _originalPhone = currentPhone;
                  _originalDate = currentDate;
                  _originalAddress = currentAddress;
          }
    }catch(e){
        if (!mounted) return;
   
        Toast.showError("Update Failed: $e", context, Icon(Icons.error));
    }finally{
      cancel();
    }


  }
  

  // create profileImage option title Widget
  Widget _profieImageOtionTitle({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      splashColor: theme.primary,
      highlightColor: theme.primary,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        child: Row(
          children: [
            Container(child: Icon(icon, color: theme.primary, size: 25)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: theme.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),
                ],
              ),
            ),

            Icon(Icons.chevron_right_rounded, color: theme.primary),
          ],
        ),
      ),
    );
  }

  
  
  
  @override
  void initState() {
    super.initState();

    //init one user document
    _userDocumentStream = _firestore
        .collection("users")
        .doc(user!.uid)
        .snapshots();

    //init all user document
    // _userQueryStream = _firestore.collection("users").snapshots();
  }

  @override
  void dispose(){
    super.dispose();
    nController.dispose();
    eController.dispose();
    pController.dispose();
    dController.dispose();
    aController.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    // final screenWidth = MediaQuery.of(context).size.width;
    // final itemWidth = (screenWidth - 16 * 2 - 4 * 8) / 4;

    return Scaffold(
      backgroundColor: theme.surface,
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
        title: Text(
          "Edit Profile",
          style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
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
          child: StreamBuilder(
            stream: _userDocumentStream,
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
          
              if (userSnapshot.hasError) {
                return Center(child: Text("${userSnapshot.error}"));
              }
          
              if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                return const Center(child: Text("User not found"));
              }
          
              final data = userSnapshot.data?.data() ?? {};
          
              final profileImage = data['profileImage'];
          
              final hasProfileImage = profileImage != null && profileImage['url'] != null;
        
        
              //initialized information data
              if(!_initialized){
                // save original values
                _originalName = data['userName'] ?? '';
                _originalEmail = data['email'] ?? '';
                _originalPhone = data['phone'] ?? '';
                _originalDate = data['dateofbirth'] ?? '';
                _originalAddress = data['address'] ?? '';
        
                pController.text = _originalPhone.isEmpty
                  ? 'Please set'
                  : _originalPhone;
                
                dController.text = _originalDate.isEmpty
                  ?'Please set'
                  : _originalDate;
        
                aController.text = _originalAddress.isEmpty
                  ?'Please set'
                  : _originalAddress;
        
                nController.text = _originalName;
                eController.text = _originalEmail;
        
                _initialized = true;
              }
              
          
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  
                  // first container--------------------------------------------------------------------------------
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                
                                // change profile image-------------------------------------------------
                                GestureDetector(
                                  
                                  onTap: () {
                                    _showBottomSheet(data);
                                  },
                                  child: Stack(
                                    alignment: Alignment.bottomRight,
                                    children: [
                                      Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: theme.inversePrimary,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(50),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                            ),
                                            child: hasProfileImage
                                                ? CachedNetworkImage(
                                                    imageUrl: profileImage['url'],
                                                    width: 110,
                                                    height: 110,
                                                    memCacheWidth: 400,
                                                    memCacheHeight: 400,
                                                    fit: BoxFit.cover,
                    
                                                    placeholder: (context, url) {
                                                      return Container(
                                                        width: 110,
                                                        height: 110,
                                                        color: Colors.grey[100],
                                                        child: const Center(
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                              ),
                                                        ),
                                                      );
                                                    },
                    
                                                    errorWidget: (context, url, error) {
                                                      return Container(
                                                        width: 110,
                                                        height: 110,
                                                        color: Colors.grey[100],
                                                        child: const Icon(
                                                          Icons.broken_image_outlined,
                                                          color: Colors.grey,
                                                        ),
                                                      );
                                                    },
                                                  )
                                                : Icon(
                                                    Icons.person_rounded,
                                                    size: 70,
                                                    color: theme.primary,
                                                  ),
                                          ),
                                        ),
                                      ),
                    
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: theme.primary,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: theme.onPrimary,
                                            width: 3,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.camera_alt,
                                          size: 17,
                                          color: theme.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                
                                ),
          
                                const SizedBox(height: 25,),
                                
                                //update information details---------------------------------------------
                                
                                  // name textField--------------------------------------------------
                                  TextField(
                                    controller: nController,
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.person_outline,
                                        size: 25,
                                      ),
                                      prefix: SizedBox(
                                        width: 120,
                                        child: Text(
                                          "Full Name",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                          "Full Name",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                    ),
                                  ),
        
        
                                  const SizedBox(height: 5),
                                  
                                  // email textField--------------------------------------------------
                                  TextField(
                                    controller: eController,
                                    readOnly: true,
                                    
                                    decoration: InputDecoration(
                                      fillColor: Colors.grey.withValues(alpha:0.4),
                                      prefixIcon: const Icon(
                                        Icons.email_outlined,
                                        size: 25,
                                      ),
                                      prefix: SizedBox(
                                        width: 120,
                                        child: Text(
                                          "Email Address",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                          "Email Address",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 5),
                                  // phone textField--------------------------------------------------
                                  TextField(
                                    controller: pController,
                                    onTap: () {
                                      if(pController.text == 'Please set'){
                                        pController.clear();
                                      }
                                     
                                    },
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.phone_android_outlined,
                                        size: 25,
                                      ),
                                      prefix: SizedBox(
                                        width: 120,
                                        child: Text(
                                          "Phone Number",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                          "Phone Number",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 5),
                                  // date of birth textField--------------------------------------------------
                                  TextField(
                                    controller: dController,
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.cake_outlined,
                                        size: 25,
                                      ),
                                      prefix: SizedBox(
                                        width: 120,
                                        child: Text(
                                          "Date of Birth",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                          "Date of Birth",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        suffixIcon: IconButton(onPressed: ()async{
        
                                          final DateTime? pickedDate = await showDatePicker(
                                            context: context,
                                            initialDate: DateTime.now(),
                                            firstDate: DateTime(1900),
                                            lastDate: DateTime.now(),
                                          );
        
                                          if (pickedDate != null) {
                                            setState(() {
                                              
                                              dController.text =
                                                "${pickedDate.day.toString().padLeft(2, '0')}/"
                                                "${pickedDate.month.toString().padLeft(2, '0')}/"
                                                "${pickedDate.year}";
                                            });
                                          }
                                        }, icon: Icon(Icons.date_range_outlined)),
                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 5),
        
                                  // Address textField--------------------------------------------------
                                  TextField(
                                    controller: aController,
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.location_city_outlined,
                                        size: 25,
                                      ),
                                      prefix: SizedBox(
                                        width: 120,
                                        child: Text(
                                          "Address",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                          "Address",
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        suffixIcon: IconButton(onPressed: ()async{
                                          if(aController.text == 'Please set'){
                                              aController.clear();
                                          }
                                          final result = await
                                          Navigator.push(context, CupertinoPageRoute(builder: (_)=> AddressPage(currentAddress: aController.text,)));
                                          if(result != null){
                                            setState(() {
                                              aController.text = result;
                                            });
                                          }
                                        }, icon: Icon(Icons.arrow_forward_ios)),
                                        floatingLabelBehavior: FloatingLabelBehavior.never,
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 5),
                                  
                                  
                    
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
          
                   const SizedBox(height: 25),
          
                  // Second Text--------------------------------------------------------------------------------
                   Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 15),
                     child: Text("Password Setting",style: TextStyle(fontSize: 20,fontWeight:FontWeight.bold,color: theme.primary),),
                   ),
                    
                    // third container--------------------------------------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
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
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width,
                            child: Column(
                            children: [
                               GestureDetector(
                                onTap: () {
                                  Navigator.push(context, CupertinoPageRoute(builder: (_)=> ChangePasswordPage(data: data,)));
                                },
                                 child: Row(
                                  children: [
                                    Icon(Icons.lock_outlined,size: 25, color: theme.primary,),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text("Change Password",style: TextStyle(fontSize: 14,fontWeight:FontWeight.w400,color: theme.primary),),),
                                    Icon(Icons.arrow_forward_ios,size: 25, color: theme.primary,),
                                  ],
                                 ),
                               )
                            ],
                            ),
                          ),
                        ),
                      ),
                    ),
          
                    const SizedBox(height: 25),
          
                    // fourth Button--------------------------------------------------------------------------------
                    Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 12),
                     child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(onPressed:(){
                        _update();
                      } , child: Text("Save Change",style: TextStyle(fontSize: 15,fontWeight:FontWeight.w500,color: theme.surface),),))
                   ),
          
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
