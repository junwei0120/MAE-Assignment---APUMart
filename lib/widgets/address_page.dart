import 'dart:ui';

import 'package:apumart/components/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AddressPage extends StatefulWidget{
  final String currentAddress;

  const AddressPage({super.key, required this.currentAddress});

  @override
  State<AddressPage> createState() => _AddressPageState();
  
}

class _AddressPageState extends State<AddressPage>{

  late TextEditingController addressController;


  void saveAddress(){
    final address  = addressController.text.trim();

    if(address.isEmpty){
      Toast.showError("Please enter your address", context, Icon(Icons.error));
      return;
    }
    Navigator.pop(context,address);
  }

  @override
  void initState() {
    super.initState();

    addressController = TextEditingController(
      text: widget.currentAddress,
    );
  }

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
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
        actions: [
          TextButton(onPressed: saveAddress, child: Text("Save"),),
        ],
        title: Text(
          "Edit Address",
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

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: addressController,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            hintText: 'Enter your address',
            labelText: 'Address',
            alignLabelWithHint: true,
            prefixIcon: const Icon(
              Icons.location_on_outlined,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ),
    );
  }
}