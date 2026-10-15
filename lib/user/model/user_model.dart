

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String userName;
  final String phone;
  final String dateofbirth;
  final String address;
  final List<String> roles;
  final String activeRole;
  final DateTime createAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.userName,
    required this.phone,
    required this.dateofbirth,
    required this.address,
    required this.activeRole,
    required this.roles,
    required this.createAt
  });

  // convert UserModel to Firestore map then firestore can call it
  Map<String, dynamic> toMap(){
    return {
      'uid': uid,
      'email': email,
      'userName': userName,
      'phone': phone,
      'dateofbirth': dateofbirth,
      'address': address,
      'roles': roles,
      'activeRole': activeRole,
      'createAt': Timestamp.fromDate(createAt),
    };
  }
}