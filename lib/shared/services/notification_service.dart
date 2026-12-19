import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:maintera/firebase_options.dart';
import '../../data/models/user_model.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final String? requestId;
  final DateTime? createdAt;
  final bool unread;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.requestId,
    this.createdAt,
    this.unread = true,
  });

  factory AppNotification.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String email,
  ) {
    final data = doc.data();
    final readBy = List<String>.from(data?['readBy'] as List? ?? const []);
    return AppNotification(
      id: doc.id,
      title: data?['title'] as String? ?? '',
      body: data?['body'] as String? ?? '',
      type: data?['type'] as String? ?? '',
      requestId: data?['requestId'] as String?,
      createdAt: (data?['createdAt'] as Timestamp?)?.toDate(),
      unread: !readBy.contains(email),
    );
  }
}

/// Handles FCM topic subscriptions, foreground display and the
/// Firestore-backed notifications feed for the signed-in user.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'mentara_requests',
    'Maintenance requests',
    description: 'Updates about maintenance requests',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<List<AppNotification>> notifications = ValueNotifier([]);
  final ValueNotifier<int> unreadCount = ValueNotifier(0);

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _feedSub;
  UserModel? _user;
  List<String> _topics = [];
  bool _feedLoaded = false;

  bool get _pushSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // Must match roleTopic()/userTopic() in functions/index.js.
  static String roleTopic(String roleId) => 'role_${roleId.toLowerCase()}';
  static String userTopic(String email) =>
      'user_${email.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9\-_.~%]'), '_')}';

  Future<void> initialize() async {
    if (!_pushSupported) return;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
      FirebaseMessaging.onMessage.listen(_showForeground);
    } catch (e) {
      debugPrint('[NotificationService] init failed: $e');
    }
  }

  Future<void> onLogin(UserModel user) async {
    await onLogout();
    _user = user;
    _listenToFeed(user);
    if (!_pushSupported) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      _topics = [roleTopic(user.role.id), userTopic(user.email)];
      for (final topic in _topics) {
        await messaging.subscribeToTopic(topic);
      }
      debugPrint('[NotificationService] Subscribed to $_topics');
    } catch (e) {
      debugPrint('[NotificationService] subscribe failed: $e');
    }
  }

  Future<void> onLogout() async {
    await _feedSub?.cancel();
    _feedSub = null;
    _feedLoaded = false;
    _user = null;
    notifications.value = [];
    unreadCount.value = 0;
    if (!_pushSupported || _topics.isEmpty) return;
    final topics = _topics;
    _topics = [];
    try {
      for (final topic in topics) {
        await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      }
    } catch (e) {
      debugPrint('[NotificationService] unsubscribe failed: $e');
    }
  }

  Future<void> markRead(String id) async {
    final email = _user?.email;
    if (email == null) return;
    await FirebaseFirestore.instance.collection('notifications').doc(id).update(
      {
        'readBy': FieldValue.arrayUnion([email]),
      },
    );
  }

  Future<void> markAllRead() async {
    final email = _user?.email;
    if (email == null) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final n in notifications.value.where((n) => n.unread)) {
      batch.update(
        FirebaseFirestore.instance.collection('notifications').doc(n.id),
        {
          'readBy': FieldValue.arrayUnion([email]),
        },
      );
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String id) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(id)
        .delete();
  }

  Future<void> clearAll() async {
    final items = List<AppNotification>.from(notifications.value);
    for (final n in items) {
      await deleteNotification(n.id);
    }
  }

  void _listenToFeed(UserModel user) {
    _feedLoaded = false;
    _feedSub = FirebaseFirestore.instance
        .collection('notifications')
        .where(
          'audiences',
          arrayContainsAny: [roleTopic(user.role.id), userTopic(user.email)],
        )
        .snapshots()
        .listen(
          (snap) {
            // Show a phone banner for notifications that arrive while the
            // app is running (not for the first load of old ones).
            if (_feedLoaded) {
              for (final change in snap.docChanges) {
                if (change.type == DocumentChangeType.added) {
                  final n = AppNotification.fromDoc(change.doc, user.email);
                  if (n.unread) _showLocalBanner(n);
                }
              }
            }
            _feedLoaded = true;
            final now = DateTime.now();
            final items =
                snap.docs
                    .map((d) => AppNotification.fromDoc(d, user.email))
                    .toList()
                  ..sort(
                    (a, b) =>
                        (b.createdAt ?? now).compareTo(a.createdAt ?? now),
                  );
            notifications.value = items;
            unreadCount.value = items.where((n) => n.unread).length;
          },
          onError: (Object e) =>
              debugPrint('[NotificationService] feed error: $e'),
        );
  }

  Future<void> _showLocalBanner(AppNotification n) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _local.show(
      id: n.id.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: n.requestId,
    );
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _local.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['requestId'] as String?,
    );
  }
}
