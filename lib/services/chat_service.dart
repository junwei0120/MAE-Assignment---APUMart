import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return user.uid;
  }

  String createChatId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();

    return '${ids[0]}_${ids[1]}';
  }

  // Get current user's chats
  Stream<QuerySnapshot<Map<String, dynamic>>> getMyChats() {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // Get messages
  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(
    String otherUserId,
  ) {
    final chatId = createChatId(currentUserId, otherUserId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots();
  }

  Future<Map<String, dynamic>?> getUserData(String uid) async {
    final userDoc = await _firestore.collection('users').doc(uid).get();

    if (!userDoc.exists) {
      return null;
    }

    final userData = userDoc.data() ?? {};

    // If this user is also a seller,
    // get shop information from sellers/{uid}
    final roles = userData['roles'];

    if (roles is List && roles.contains('seller')) {
      final sellerDoc = await _firestore.collection('sellers').doc(uid).get();

      if (sellerDoc.exists) {
        final sellerData = sellerDoc.data() ?? {};

        // Add seller information into userData
        userData['shopName'] = sellerData['shopName'];

        // Seller profile image
        if (sellerData['profileImage'] != null) {
          userData['profileImage'] = sellerData['profileImage'];
        }
      }
    }

    return userData;
  }

  // Get display name for chat
  String getDisplayName(Map<String, dynamic>? data) {
    if (data == null) {
      return '';
    }

    // Seller → use shop name
    final roles = data['roles'];

    if (roles is List && roles.contains('seller')) {
      final shopName = data['shopName']?.toString();

      if (shopName != null && shopName.isNotEmpty) {
        return shopName;
      }
    }

    // Buyer → use user name
    return data['userName']?.toString() ?? data['shopName']?.toString() ?? '';
  }

  // Get profile/shop image URL
  String? getDisplayImageUrl(Map<String, dynamic>? data) {
    if (data == null) {
      return null;
    }

    final profileImage = data['profileImage'];

    if (profileImage is String && profileImage.isNotEmpty) {
      return profileImage;
    }

    if (profileImage is Map) {
      final url = profileImage['url']?.toString();

      if (url != null && url.isNotEmpty) {
        return url;
      }
    }

    return null;
  }

  // Get profile image URL
  String? getProfileImageUrl(Map<String, dynamic>? data) {
    if (data == null) {
      return null;
    }

    final profileImage = data['profileImage'];

    if (profileImage is String) {
      return profileImage;
    }

    if (profileImage is Map) {
      return profileImage['url']?.toString();
    }

    return null;
  }

  // Mark everything the other user sent me as seen + reset my unread counter

  Future<void> markAsRead(String otherUserId) async {
    final me = currentUserId;

    final chatId = createChatId(me, otherUserId);

    final chatRef = _firestore.collection('chats').doc(chatId);

    final chatSnap = await chatRef.get();
    if (!chatSnap.exists) return;

    // 1. Get all unseen messages received by the current user.
    final unseen = await chatRef
        .collection('messages')
        .where('receiverId', isEqualTo: me)
        .where('seen', isEqualTo: false)
        .get();

    // 2. Get unread chat notifications for this conversation.
    final notificationSnap = await _firestore
        .collection('notification')
        .doc(me)
        .collection('items')
        .where('type', isEqualTo: 'chat')
        .where('chatId', isEqualTo: chatId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();

    // 3. Mark messages as seen.
    for (final doc in unseen.docs) {
      batch.update(doc.reference, {'seen': true});
    }

    // 4. Mark related chat notifications as read.
    for (final doc in notificationSnap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    // 5. Reset this user's unread count.
    batch.update(chatRef, {'unreadCount.$me': 0});

    await batch.commit();
  }

  // --------------------------------------------------
  // Public send methods
  // --------------------------------------------------

  Future<void> sendTextMessage({
    required String otherUserId,
    required String message,
  }) {
    return _sendMessage(
      otherUserId: otherUserId,
      type: 'text',
      message: message,
      lastMessageText: message,
    );
  }

  Future<void> sendImageMessage({
    required String otherUserId,
    required File file,
    required String fileName,
  }) async {
    final upload = await _uploadAttachment(
      otherUserId: otherUserId,
      file: file,
      fileName: fileName,
    );

    await _sendMessage(
      otherUserId: otherUserId,
      type: 'image',
      lastMessageText: '📷 Photo',
      extra: upload,
    );
  }

  // recall message
  Future<void> recallMessage({
    required String otherUserId,
    required String messageId,
  }) async {
    final currentUid = currentUserId;

    final chatId = createChatId(currentUid, otherUserId);

    final messageRef = _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId);

    final messageSnap = await messageRef.get();

    if (!messageSnap.exists) {
      throw Exception('Message not found');
    }

    final data = messageSnap.data();

    if (data?['senderId'] != currentUid) {
      throw Exception('You can only recall your own message');
    }

    await messageRef.update({
      'message': '',
      'type': 'recalled',
      'recalled': true,
      'recalledAt': FieldValue.serverTimestamp(),
    });
  }

  // --------------------------------------------------
  // Private helpers
  // --------------------------------------------------

  // Upload to Storage: chats/{chatId}/{timestamp}_{fileName}
  Future<Map<String, dynamic>> _uploadAttachment({
    required String otherUserId,
    required File file,
    required String fileName,
  }) async {
    final chatId = createChatId(currentUserId, otherUserId);

    // Make sure the local file still exists
    if (!await file.exists()) {
      throw Exception('Image file does not exist');
    }

    final fileSize = await file.length();

    if (fileSize == 0) {
      throw Exception('Image file is empty');
    }

    final safeName = fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');

    final extension = fileName.split('.').last.toLowerCase();

    String contentType;

    switch (extension) {
      case 'jpg':
      case 'jpeg':
        contentType = 'image/jpeg';
        break;

      case 'png':
        contentType = 'image/png';
        break;

      case 'heic':
        contentType = 'image/heic';
        break;

      case 'heif':
        contentType = 'image/heif';
        break;

      case 'webp':
        contentType = 'image/webp';
        break;

      case 'gif':
        contentType = 'image/gif';
        break;

      default:
        contentType = 'application/octet-stream';
    }

    debugPrint(
      '📷 Uploading image:\n'
      'path: ${file.path}\n'
      'name: $fileName\n'
      'size: $fileSize bytes\n'
      'type: $contentType',
    );

    final ref = FirebaseStorage.instance.ref().child(
      'chats/$chatId/'
      '${DateTime.now().millisecondsSinceEpoch}_$safeName',
    );

    final metadata = SettableMetadata(contentType: contentType);

    try {
      await ref.putFile(file, metadata);

      final downloadUrl = await ref.getDownloadURL();

      return {
        'fileUrl': downloadUrl,
        'fileName': fileName,
        'fileSize': fileSize,
      };
    } on FirebaseException catch (e) {
      debugPrint(
        '❌ Firebase Storage upload failed\n'
        'code: ${e.code}\n'
        'message: ${e.message}',
      );

      rethrow;
    }
  }

  Future<void> _sendMessage({
    required String otherUserId,
    required String type,
    required String lastMessageText,
    String message = '',
    Map<String, dynamic> extra = const {},
  }) async {
    final currentUid = currentUserId;

    final chatId = createChatId(currentUid, otherUserId);

    final chatRef = _firestore.collection('chats').doc(chatId);

    final messageRef = chatRef.collection('messages').doc();

    final currentUserData = await getUserData(currentUid);

    final otherUserData = await getUserData(otherUserId);

    final currentUserName = getDisplayName(currentUserData);

    final otherUserName = getDisplayName(otherUserData);

    final currentUserImage = getDisplayImageUrl(currentUserData);

    final otherUserImage = getDisplayImageUrl(otherUserData);

    await _firestore.runTransaction((transaction) async {
      final chatSnapshot = await transaction.get(chatRef);

      int otherUnreadCount = 0;

      if (chatSnapshot.exists) {
        final data = chatSnapshot.data();

        final unread = data?['unreadCount'];

        if (unread is Map) {
          final value = unread[otherUserId];

          if (value is int) {
            otherUnreadCount = value;
          }
        }
      }

      otherUnreadCount++;

      final timestamp = FieldValue.serverTimestamp();

      transaction.set(chatRef, {
        'participants': [currentUid, otherUserId],
        'participantNames': {
          currentUid: currentUserName,
          otherUserId: otherUserName,
        },
        'participantImages': {
          currentUid: currentUserImage ?? '',
          otherUserId: otherUserImage ?? '',
        },
        'lastMessage': lastMessageText,
        'lastMessageType': type,
        'lastMessageTime': timestamp,
        'lastSenderId': currentUid,
        'unreadCount': {currentUid: 0, otherUserId: otherUnreadCount},
      }, SetOptions(merge: true));

      transaction.set(messageRef, {
        'senderId': currentUid,
        'receiverId': otherUserId,
        'message': message,
        'type': type,
        'timestamp': timestamp,
        'seen': false,
        ...extra,
      });
    });
  }
}
