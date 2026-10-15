

class UserApplySeller {
  final String uid;
  final String userName;
  final String email;
  final String phone;
  final String shopName;
  final String shopDescription;
  final String shopAddress;
  final String status;
  final DateTime submittedAt;

  UserApplySeller({
    required this.uid,
    required this.userName,
    required this.email,
    required this.phone,
    required this.shopName,
    required this.shopDescription,
    required this.shopAddress,
    required this.status,
    required this.submittedAt,
  });

  Map<String, dynamic> toMap(){
    return {
      'uid': uid,
      'userName': userName,
      'email': email,
      'phone': phone,
      'shopName': shopName,
      'shopDescription': shopDescription,
      'shopAddress': shopAddress,
      'status': status,
      'submittedAt': submittedAt,
    };
  }
}