// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class SProfilePage extends StatefulWidget {
  const SProfilePage({super.key});

  @override
  State<SProfilePage> createState() => _SProfilePageState();
}

class _SProfilePageState extends State<SProfilePage> {

  bool _initialized = false;

  String _originalName = '';
  String _originalDes = '';
  String _originalAddress = '';
  String _originalPhone = '';

  final _firestore = FirebaseFirestore.instance;

  final User? user = FirebaseAuth.instance.currentUser;

  final ImagePicker _imagePicker = ImagePicker();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _sellerDocumentStream;
  //late final Stream<QuerySnapshot<Map<String, dynamic>>> _userQueryStream;

  final TextEditingController nController = TextEditingController();
  final TextEditingController dController = TextEditingController();
  final TextEditingController aController = TextEditingController();
  final TextEditingController pController = TextEditingController();

  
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
          .collection("sellers")
          .doc(currentUser.uid)
          .update({"profileImage": FieldValue.delete()});

      Toast.showSuccess("Profile picture removed", context, Icon(Icons.done));
    } catch (e) {
      debugPrint("Delete profile error: $e");
    }finally{
      cancel();
    }


  }
  
  Future<void>_changeProfileCamera()async{
    try{
      final XFile? pickCamera = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 30);

      if(pickCamera == null){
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

      await _uploadProfileImage(File(croppedFile.path));
    }catch(e){
      debugPrint("Change profile Camera error: $e");
    }
  }
  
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
  
  Future<void>_uploadProfileImage(File imageFile)async{
    final cancel = Toast.showLoadingToast(context);

    try{
      if (user == null){
        return;
      }

      final uid = user!.uid;

      const fileName = 'sellerProfile.jpg';

      final storageRef = FirebaseStorage.instance
                  .ref()
                  .child("profileImage")
                  .child(uid)
                  .child(fileName);

      await storageRef.putFile(imageFile);

      final downloadUrl = await storageRef.getDownloadURL();

      await _firestore
          .collection("sellers")
          .doc(uid)
          .update({
            'profileImage':{
              'url' : downloadUrl,
              'path' :'profileImage/$uid/sellerProfile.jpg'
            }
          });
          cancel();
          if (!mounted) return;
    }catch(e){
        debugPrint("upload failed: $e");
    }
  }
  
  Future<void>_showShopImageActionSheet(Map<String, dynamic> data)async{
    final profileImage = data['profileImage'];

    final hasProfileImage = profileImage != null && profileImage['url'] != null;

    showCupertinoModalPopup(
      context: context,
      builder: (context) {
        return CupertinoActionSheet(
          title: const Text("Shop Image"),
          message: const Text("Choose how you want to update your shop image"),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _changeProfileCamera();
              },
              child: const Text("Take Photo"),
            ),

            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _changeProfileImage();
              },
              child: const Text("Choose from Gallery"),
            ),

            if(hasProfileImage)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () async{
                  Navigator.pop(context);
                  await _deleteProfilePicture(data);
                },
                child: const Text("Remove Image"),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
        );
      },
    );
  }



  // manage background image
  Future<void> _deleteBackgroundPicture(Map<String, dynamic> data) async {
     final currentUser = FirebaseAuth.instance.currentUser;

     if (currentUser == null) return;

     final backgroundImage = data["backgroundImage"];

      if (backgroundImage == null) return;

      final cancel = Toast.showLoadingToast(context);

      try {
      final backgroundimageUrl = backgroundImage["url"];

      if (backgroundimageUrl != null && backgroundimageUrl.toString().isNotEmpty) {
        try {
          await FirebaseStorage.instance.refFromURL(backgroundimageUrl).delete();
        } catch (e) {
          debugPrint("Background Storage delete failed: $e");
        }
      }

      await FirebaseFirestore.instance
          .collection("sellers")
          .doc(currentUser.uid)
          .update({"backgroundImage": FieldValue.delete()});

      Toast.showSuccess("Background picture removed", context, Icon(Icons.done));
    } catch (e) {
      debugPrint("Delete Background picture error: $e");
    }finally{
      cancel();
    }

  }
  
  Future<void>_changeBackgroundCamera()async{
    try{
      final XFile? pickCamera = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 30);

      if(pickCamera == null){
        Toast.showError("cancel", context, Icon(Icons.error_outline));
        return;
      }

      final CroppedFile? croppedFileRectangle = await ImageCropper().cropImage(
        sourcePath: pickCamera.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: Theme.of(context).colorScheme.surface,
            toolbarWidgetColor: Theme.of(context).colorScheme.primary,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.rectangle,
          ),

          IOSUiSettings(
            title: 'Crop Picture Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            cropStyle: CropStyle.rectangle,
          ),
        ],
      );

      if (croppedFileRectangle == null) {
              return;
          }

      await _uploadBackgroundImage(File(croppedFileRectangle.path));
    }catch(e){
      debugPrint("Change background Camera error: $e");
    }
  }
  
  Future<void> _changeBackgroundImage() async {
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
      final CroppedFile? croppedFileRectangle = await ImageCropper().cropImage(
        sourcePath: pickImage.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: Theme.of(context).colorScheme.surface,
            toolbarWidgetColor: Theme.of(context).colorScheme.primary,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.rectangle,
          ),

          IOSUiSettings(
            title: 'Crop Profile Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            cropStyle: CropStyle.rectangle,
          ),
        ],
      );

      if (croppedFileRectangle == null) {
        return;
      }

      //upload to firebase storage
      await _uploadBackgroundImage(File(croppedFileRectangle.path));
    } catch (e) {
      debugPrint("Change background image error: $e");
    }
  }

  Future<void>_uploadBackgroundImage(File imageFile)async{
    final cancel = Toast.showLoadingToast(context);

    try{
      if (user == null){
        return;
      }

      final uid = user!.uid;

      const fileName = 'sellerBackgroundPicture.jpg';

      final storageRef = FirebaseStorage.instance
                  .ref()
                  .child("profileImage")
                  .child(uid)
                  .child(fileName);

      await storageRef.putFile(imageFile);

      final downloadUrl = await storageRef.getDownloadURL();

      await _firestore
          .collection("sellers")
          .doc(uid)
          .update({
            'backgroundImage':{
              'url' : downloadUrl,
              'path' :'profileImage/$uid/sellerBackgroundPicture.jpg'
            }
          });
          cancel();
          if (!mounted) return;
    }catch(e){
        debugPrint("upload failed: $e");
    }
  }

  Future<void>_showShopImageActionSheet2(Map<String, dynamic> data)async{
    final backgroundImage = data['backgroundImage'];

    final hasbackgroundImage = backgroundImage != null && backgroundImage['url'] != null;

    showCupertinoModalPopup(
      context: context,
      builder: (context) {
        return CupertinoActionSheet(
          title: const Text("Shop Image"),
          message: const Text("Choose how you want to update your shop image"),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _changeBackgroundCamera();
              },
              child: const Text("Take Photo"),
            ),

            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _changeBackgroundImage();
              },
              child: const Text("Choose from Gallery"),
            ),

            if(hasbackgroundImage)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () async{
                  Navigator.pop(context);
                  await _deleteBackgroundPicture(data);
                },
                child: const Text("Remove Image"),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
        );
      },
    );
  }

  
  Future<void>_updateProfile()async{
    final currenctuser = FirebaseAuth.instance.currentUser;

    final  currentName = nController.text.trim();
    final  currentDes = dController.text.trim();
    final  currentAddress = aController.text.trim();
    final  currentPhone = pController.text.trim();

    if (currentName.isEmpty ||
      currentDes.isEmpty ||
      currentPhone.isEmpty ||
      currentAddress.isEmpty) {
        
        Toast.showError("Please enter all information", context, Icon(Icons.error));
        return;
    }

    if(currentName == _originalName &&
       currentDes == _originalDes &&
       currentPhone == _originalPhone &&
       currentAddress == _originalAddress){
        Toast.showError("Nothing changed", context, Icon(Icons.error));
        return;
       }
       final cancel = Toast.showLoadingToast(context);

       try{

            await _firestore
                  .collection("sellers")
                  .doc(currenctuser!.uid)
                  .update({
                    'shopName': currentName,
                    'shopDescription': currentDes,
                    'shopAddress': currentAddress,
                    'phone': currentPhone,
                  });
                  Toast.showSuccess("Update Success", context, Icon(Icons.done));

                  // Update our original values
                  _originalName = currentName;
                  _originalDes = currentDes;
                  _originalPhone = currentPhone;
                  _originalAddress = currentAddress;

    }catch(e){
        if (!mounted) return;
   
        Toast.showError("Update Failed: $e", context, Icon(Icons.error));
    }finally{
      cancel();
    }
  }
  
  
  
  
  
  @override
  void initState() {
    super.initState();

    //init one user document
    _sellerDocumentStream = _firestore
        .collection("sellers")
        .doc(user!.uid)
        .snapshots();

    //init all user document
    // _userQueryStream = _firestore.collection("users").snapshots();
  }

  @override
  void dispose() {
    super.dispose();
    nController.dispose();
    dController.dispose();
    pController.dispose();
    aController.dispose();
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
        title: Text("Edit Shop Profile"),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: CupertinoButton.tinted(
              child: Text("Save"), 
              onPressed: (){
                _updateProfile();
              }
              ),
          ),
        ],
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

      // body shop profile
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Column(
                children: [
                  // first container image----------------------------------------------------
                  StreamBuilder(
                    stream: _sellerDocumentStream,
                    builder: (context, sellerSnapshot) {
                      if (sellerSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (sellerSnapshot.hasError) {
                        return Center(child: Text("${sellerSnapshot.error}"));
                      }

                      if (!sellerSnapshot.hasData ||
                          !sellerSnapshot.data!.exists) {
                        return const Center(child: Text("User not found"));
                      }

                      final data = sellerSnapshot.data?.data() ?? {};

                      final profileImage = data['profileImage'];

                      final backgroundImage = data['backgroundImage'];

                      final hasbackgroundImage = backgroundImage != null && backgroundImage['url'] != null;

                      final hasProfileImage =
                          profileImage != null && profileImage['url'] != null;

                    if (!_initialized) {
                      _originalName = data['shopName'] ?? '';
                      _originalDes = data['shopDescription'] ?? '';
                      _originalAddress = data['shopAddress'] ?? '';
                      _originalPhone = data['phone'] ?? '';

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted || _initialized) return;

                        nController.text = _originalName;
                        dController.text = _originalDes;
                        aController.text = _originalAddress;
                        pController.text = _originalPhone;

                        _initialized = true;
                      });
                    }

                      return Column(
                          children: [

                            // first container background image----------------------------------------------------
                            GestureDetector(
                              onTap: () {
                                _showShopImageActionSheet(data);
                              },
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
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "Shop Profile Image",
                                          style: TextStyle(color: theme.primary),
                                        ),
                              
                                        const Spacer(),

                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(50),
                                            child: Container(
                                              height: 80,
                                              width: 80,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: theme.secondary
                                              ),
                                              child: hasProfileImage
                                                    ? CachedNetworkImage(
                                                        imageUrl: profileImage['url'],
                                                        memCacheWidth: 300,
                                                        memCacheHeight: 300,
                                                        fit: BoxFit.cover,
                              
                                                        placeholder: (context, url) {
                                                          return Container(
                                                            width: 80,
                                                            height: 80,
                                                            color: Colors.grey[100],
                                                            child: const Center(
                                                              child:
                                                                  CircularProgressIndicator(
                                                                    strokeWidth: 2,
                                                                  ),
                                                            ),
                                                          );
                                                        },
                              
                                                        errorWidget:
                                                            (context, url, error) {
                                                              return Container(
                                                                width: 110,
                                                                height: 110,
                                                                color:
                                                                    Colors.grey[100],
                                                                child: const Icon(
                                                                  Icons
                                                                      .broken_image_outlined,
                                                                  color: Colors.grey,
                                                                ),
                                                              );
                                                            },
                                                      )
                                                    : Icon(
                                                        Icons.person_rounded,
                                                        size: 50,
                                                        color: theme.primary,
                                                      ),
                                              
                                            ),
                                          ),
                                        
                                        Icon(
                                          Icons.arrow_forward_ios,
                                          color: theme.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 15,),

                            // second container background image----------------------------------------------------
                            GestureDetector(
                              onTap: () {
                                _showShopImageActionSheet2(data);
                              },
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
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                            Padding(
                                              padding: const EdgeInsets.all(8.0),
                                              child: Text(
                                                "Shop Background Image",
                                                style: TextStyle(color: theme.primary),
                                              ),
                                            ),
                                                                    
                                            Container(
                                              width: double.infinity,
                                              height: 250,
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(15),
                                                shape: BoxShape.rectangle,
                                                color: theme.inversePrimary,
                                              ),
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.rectangle,
                                                  ),
                                                  child: hasbackgroundImage
                                                        ? CachedNetworkImage(
                                                            imageUrl: backgroundImage['url'],
                                                            memCacheWidth: 500,
                                                            memCacheHeight: 500,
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
                                                                    
                                                            errorWidget:
                                                                (context, url, error) {
                                                                  return Container(
                                                                    width: 110,
                                                                    height: 110,
                                                                    color:
                                                                        Colors.grey[100],
                                                                    child: const Icon(
                                                                      Icons
                                                                          .broken_image_outlined,
                                                                      color: Colors.grey,
                                                                    ),
                                                                  );
                                                                },
                                                          )
                                                        : Icon(
                                                            Icons.image_outlined,
                                                            size: 70,
                                                            color: theme.primary,
                                                          ),
                                                  
                                                ),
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

                  const SizedBox(height: 10),

                  // third container namge----------------------------------------------------
                  Container(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Shop Name",
                              style: TextStyle(color: theme.primary),
                            ),
                            const SizedBox(height: 10),

                            // name textField--------------------------------------------------
                            TextField(
                              controller: nController,
                              decoration: InputDecoration(
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.never,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // fourth container des----------------------------------------------------
                  Container(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Shop Description",
                              style: TextStyle(color: theme.primary),
                            ),
                            const SizedBox(height: 10),

                            // description textField--------------------------------------------------
                            TextField(
                              controller: dController,
                              maxLength: 100,
                              maxLines: 3,
                              decoration: InputDecoration(
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.never,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // fifth container address----------------------------------------------------
                  Container(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Shop Address",
                              style: TextStyle(color: theme.primary),
                            ),
                            const SizedBox(height: 10),

                            // address textField--------------------------------------------------
                            TextField(
                              controller: aController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.never,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // six container phone----------------------------------------------------
                  Container(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Phone Number",
                              style: TextStyle(color: theme.primary),
                            ),
                            const SizedBox(height: 10),

                            // phone textField--------------------------------------------------
                            TextField(
                              controller: pController,
                              decoration: InputDecoration(
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.never,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
