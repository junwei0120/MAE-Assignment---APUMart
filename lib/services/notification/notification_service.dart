import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:apumart/core/routes/navigator_key.dart';
import 'package:apumart/views/shared/chat_room_page.dart';
import 'package:apumart/views/shared/notification_his_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


class NotificationService {
  NotificationService._internal();

  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<QuerySnapshot>? _notificationSubscription;

  StreamSubscription<User?>? _authSubscription;
  
  String? _listeningUid;

  bool _pendingNotification = false;

  Map<String, dynamic>? _pendingNotificationData;

  bool get hasPendingNotification => _pendingNotification;

  bool _initialized = false;
  


Future<void> initialize() async {
  if (_initialized) return;

  await _initializeLocalNotifications();

  if (!kIsWeb && Platform.isIOS) {
    await _initializeIOSLocalNotification();
  }

  if (!kIsWeb && Platform.isAndroid) {
    await requestAndroidPermission();
    await getAndSaveAndroidToken();
    _listenToAndroidTokenRefresh();
    _listenToAndroidForegroundMessages();
    _listenToAndroidNotificationOpened();
    await _checkInitialNotification();
  }

  // Listen for login, logout and account changes.
  _authSubscription ??= _auth.authStateChanges().listen(
    (user) async {
      if (!Platform.isIOS || kIsWeb) return;

      if (user == null) {
        await stopListeningToNotifications();
        _listeningUid = null;
        debugPrint('iOS notification listener stopped: logged out.');
        return;
      }

      if (_listeningUid == user.uid) return;

      await stopListeningToNotifications();
      _listeningUid = user.uid;

      await startListeningToNotifications();
      debugPrint('already login iOS notification start listener.');
    },
    onError: (Object error) {
      debugPrint('Auth state listener error: $error');
    },
  );

  _initialized = true;
}


  // local notification initialization
  Future<void> _initializeLocalNotifications() async {
    // Android notification settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // ios notification settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotificationsPlugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Android notification channel
    if (!kIsWeb && Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'apumart_default',
        'APUMart Notifications',
        description: 'Notifications from APUMart',
        importance: Importance.high,
        playSound: true,
      );

      await _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }
  }

  // ios local notification
  Future<void> _initializeIOSLocalNotification() async {
    final iosPlugin = _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);

    debugPrint('iOS local notification initialized.');
  }

  Future<void> requestAndroidPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'Android notification permission: '
      '${settings.authorizationStatus}',
    );
  }

  Future<void> getAndSaveAndroidToken() async {
    final user = _auth.currentUser;

    if (user == null) {
      debugPrint('No logged-in user.');
      return;
    }

    final token = await _messaging.getToken();

    if (token == null) {
      debugPrint('FCM token is null.');
      return;
    }

    debugPrint('Android FCM token: $token');

    await _saveAndroidToken(uid: user.uid, token: token);
  }

  Future<void> _saveAndroidToken({
    required String uid,
    required String token,
  }) async {
    final deviceId = token.hashCode.toString();

    String platform = 'unknown';

    if (kIsWeb) {
      platform = 'web';
    } else if (Platform.isAndroid) {
      platform = 'android';
    } else if (Platform.isIOS) {
     platform = 'ios';
    }

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(deviceId)
        .set({
          'fcmToken': token,
          'platform': platform,
          'enabled': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });

    debugPrint('Android FCM token saved.');
  }

  // listen to ios notification
  Future<void> startListeningToNotifications() async {
    if (kIsWeb || !Platform.isIOS) return;

    final user = _auth.currentUser;

    if (user == null) {
      debugPrint('No logged-in user.');
      return;
    }

      // Prevent duplicate listeners for the same user.
  if (_listeningUid != user.uid) {
    debugPrint('Listener user changed to ${user.uid}');
  }

    await _notificationSubscription?.cancel();
    _notificationSubscription = null;

    bool firstSnapshot = true;

    _notificationSubscription = _firestore
        .collection('notification')
        .doc(user.uid)
        .collection('items')
        .snapshots()
        .listen((snapshot) {
          if (firstSnapshot) {
            firstSnapshot = false;

            debugPrint(
              'iOS notification listener started. '
              'Existing notifications ignored.',
            );

            return;
          }
          for (final change in snapshot.docChanges) {
            if (change.type != DocumentChangeType.added) {
              continue;
            }

            final data = change.doc.data();

            if (data == null) {
              continue;
            }

            if (data['isRead'] == true) {
              continue;
            }


            showLocalNotification(
              title: data['title'] ?? 'APUMart',
              body: data['message'] ?? '',
              payload: jsonEncode({
                'type': data['type'] ?? '',
                'notificationId': change.doc.id,

                // Chat notification
                'otherUserId': data['senderId'] ?? '',
                'otherUserName': data['title'] ?? '',

                // Keep these too if you need them later
                'chatId': data['chatId'] ?? '',
                'senderId': data['senderId'] ?? '',
              }),
            );
          }
        });
  }

  Future<void> stopListeningToNotifications() async {
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
  }

  void _listenToAndroidTokenRefresh() {
    _messaging.onTokenRefresh.listen(
      (newToken) async {
        final user = _auth.currentUser;

        if (user == null) return;

        await _saveAndroidToken(uid: user.uid, token: newToken);
      },
      onError: (error) {
        debugPrint('FCM token refresh error: $error');
      },
    );
  }

  // android foreground
  void _listenToAndroidForegroundMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📱 Android foreground notification received.');
      debugPrint('Message ID: ${message.messageId}');
      debugPrint('Data: ${message.data}');

      final notification = message.notification;

      final Map<String, dynamic> data = {
        ...message.data,

        // Make chat fields consistent
        'otherUserId':
            message.data['otherUserId'] ??
            message.data['senderId'] ??
            '',

        'otherUserName':
            message.data['otherUserName'] ??
            notification?.title ??
            message.data['title'] ??
            '',
      };

      final String title =
          notification?.title ??
          message.data['title'] ??
          'APUMart';

      final String body =
          notification?.body ??
          message.data['body'] ??
          '';

      debugPrint('🔔 Notification type: ${data['type']}');
      debugPrint('👤 otherUserId: ${data['otherUserId']}');
      debugPrint('👤 otherUserName: ${data['otherUserName']}');

      showLocalNotification(
        title: title,
        body: body,
        payload: jsonEncode(data),
      );
    });
  }

  // android background
  void _listenToAndroidNotificationOpened() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('📱 Android notification opened from background.');
      debugPrint('Message ID: ${message.messageId}');
      debugPrint('Data: ${message.data}');

      final notification = message.notification;

      final Map<String, dynamic> data = {
        ...message.data,

        'otherUserId':
            message.data['otherUserId'] ??
            message.data['senderId'] ??
            '',

        'otherUserName':
            message.data['otherUserName'] ??
            notification?.title ??
            message.data['title'] ??
            '',
      };

      final String type =
          data['type']?.toString() ?? '';

      debugPrint('🔔 Notification type: $type');
      debugPrint(
        '👤 otherUserId: ${data['otherUserId']}',
      );
      debugPrint(
        '👤 otherUserName: ${data['otherUserName']}',
      );

      if (type == 'chat') {
        _openChatRoom(data);
      } else {
        _openNotificationPage(
          notificationData: data,
        );
      }
    });
  }

  // android terminated
  Future<void> _checkInitialNotification() async {
    if (!kIsWeb && Platform.isAndroid) {
      final RemoteMessage? message =
          await _messaging.getInitialMessage();

      debugPrint(
        'getInitialMessage = ${message != null}',
      );

      if (message != null) {
        debugPrint(
          'FCM initial message ID: ${message.messageId}',
        );

        debugPrint(
          'FCM initial data: ${message.data}',
        );

        final notification = message.notification;

        _pendingNotificationData = {
          ...message.data,

          'otherUserId':
              message.data['otherUserId'] ??
              message.data['senderId'] ??
              '',

          'otherUserName':
              message.data['otherUserName'] ??
              notification?.title ??
              message.data['title'] ??
              '',
        };

        _pendingNotification = true;

        debugPrint(
          '📦 Pending notification data: '
          '$_pendingNotificationData',
        );

        return;
      }
    }

    // Check local notification launch
    final details =
        await _localNotificationsPlugin
            .getNotificationAppLaunchDetails();

    debugPrint(
      'local notification launched = '
      '${details?.didNotificationLaunchApp}',
    );

    if (details?.didNotificationLaunchApp ?? false) {
      debugPrint(
        'App opened from local notification.',
      );

      final payload =
          details?.notificationResponse?.payload;

      debugPrint(
        '📦 Local notification payload: $payload',
      );

      if (payload != null && payload.isNotEmpty) {
        try {
          final Map<String, dynamic> data =
              jsonDecode(payload);

          _pendingNotificationData = data;

          debugPrint(
            '📦 Pending local notification: $data',
          );
        } catch (e) {
          debugPrint(
            '❌ Failed to decode local notification: $e',
          );
        }
      }

      _pendingNotification = true;
    }
  }

  // local notification tap
  void _onNotificationTapped(
    NotificationResponse response,
  ) {
    debugPrint('🔔 Local notification tapped.');

    final payload = response.payload;

    debugPrint('📦 Payload: $payload');

    if (payload == null || payload.isEmpty) {
      _openNotificationPage();
      return;
    }

    try {
      final Map<String, dynamic> data =
          jsonDecode(payload);

      final String type =
          data['type']?.toString() ?? '';

      debugPrint('🔔 Notification type: $type');

      if (type == 'chat') {
        _openChatRoom(data);
      } else {
        _openNotificationPage(
          notificationData: data,
        );
      }

    } catch (e) {

      debugPrint(
        '❌ Failed to decode notification payload: $e',
      );

      // If payload cannot be decoded,
      // open normal notification history.
      _openNotificationPage();
    }
  }

  // open chat room
  void _openChatRoom(
    Map<String, dynamic> data,
  ) {
    final navigator = navigatorKey.currentState;

    if (navigator == null) {
      debugPrint(
        '❌ Navigator is not ready.',
      );

      _pendingNotification = true;
      return;
    }

    _pendingNotification = false;

    // Get chat information from notification
    final String? otherUserId =
        data['otherUserId']?.toString();

    final String otherUserName =
        data['otherUserName']?.toString() ?? '';

    debugPrint(
      '💬 Opening ChatRoom',
    );

    debugPrint(
      'otherUserId: $otherUserId',
    );

    debugPrint(
      'otherUserName: $otherUserName',
    );

    // -----------------------------------------------
    // Check otherUserId
    // -----------------------------------------------

    if (otherUserId == null ||
        otherUserId.isEmpty) {

      debugPrint(
        '❌ otherUserId is missing.',
      );

      // Fallback to notification history
      _openNotificationPage(
        notificationData: data,
      );

      return;
    }

    // -----------------------------------------------
    // Open ChatRoom
    // -----------------------------------------------

    navigator.push(
      CupertinoPageRoute(
        builder: (_) => ChatRoomPage(
          otherUserId: otherUserId,
          otherUserName: otherUserName,
        ),
      ),
    );
  }

  // OPEN NOTIFICATION PAGE
  void _openNotificationPage({
    Map<String, dynamic>? notificationData,
  }) {
    final navigator = navigatorKey.currentState;

    // Navigator not ready yet
    if (navigator == null) {

      debugPrint(
        '❌ Navigator is not ready.',
      );

      _pendingNotification = true;

      return;
    }

    _pendingNotification = false;

    navigator.push(
      CupertinoPageRoute(
        builder: (_) => NotificationHisPage(
          notificationData:
             [],
        ),
      ),
    );
  }

  // OPEN PENDING NOTIFICATION
  void openPendingNotification() {
    if (!_pendingNotification) {
      return;
    }

    debugPrint(
      '📦 Opening pending notification: '
      '$_pendingNotificationData',
    );

    final navigator = navigatorKey.currentState;

    if (navigator == null) {
      debugPrint('❌ Navigator is still null.');
      return;
    }

    final data = _pendingNotificationData;

    _pendingNotification = false;
    _pendingNotificationData = null;

    if (data == null || data.isEmpty) {
      debugPrint(
        '⚠️ No notification data. '
        'Opening notification history.',
      );

      _openNotificationPage();
      return;
    }

    final String type =
        data['type']?.toString() ?? '';

    debugPrint(
      '🔔 Pending notification type: $type',
    );

    if (type == 'chat') {
      _openChatRoom(data);
    } else {
      _openNotificationPage(
        notificationData: data,
      );
    }
  }

  // show local notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'apumart_default',
          'APUMart Notifications',
          channelDescription: 'APUMart Notifications',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final int notificationId = DateTime.now().millisecondsSinceEpoch.remainder(
      100000,
    );

    await _localNotificationsPlugin.show(
      id: notificationId, // notification ID
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> removeCurrentDeviceToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint('No logged-in user.');
      return;
    }

    // iOS does not use FCM
    if (!kIsWeb && Platform.isIOS) {
      debugPrint(
        'iOS logout: no FCM token to remove.',
      );
      return;
    }

    // Only Android uses FCM
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final token = await _messaging.getToken();

        if (token == null) {
          debugPrint('No FCM token found.');
          return;
        }

        final deviceId = token.hashCode.toString();

        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('devices')
            .doc(deviceId)
            .delete();

        debugPrint(
          'Android device token removed from Firestore.',
        );

        await _messaging.deleteToken();

        debugPrint(
          'Android FCM token deleted.',
        );
      } catch (e) {
        debugPrint(
          'Error removing Android FCM token: $e',
        );
      }
    }
  }
}
