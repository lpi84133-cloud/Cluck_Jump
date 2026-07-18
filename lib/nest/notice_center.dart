import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'session_bag.dart';
import 'ua_maker.dart';

// ============================================================
// NOTICE CENTER — Firebase Messaging + local notification display
// ============================================================
// Cold-start taps (app was killed) save the link so the shell opens it
// on next boot. Warm taps (background / foreground) deliver the link
// live via [onLink] without persisting it — push links are one-time.
//
// The Android notification channel id here MUST match the manifest
// meta-data `default_notification_channel_id`. The small icon is a
// dedicated fire vector drawable, never the launcher icon.
// ============================================================

// Cluck-Jump-unique constants. If any of these three change, keep them
// synced everywhere (Manifest meta-data + drawable resource name).
const String kBellChannelId = 'cluck_jump_bell';
const String kBellChannelName = 'Cluck Jump alerts';
const String _smallIcon = '@drawable/ic_notification';

@pragma('vm:entry-point')
Future<void> _bgSink(RemoteMessage message) async {
  // OS renders background notifications; tap is processed on
  // resume (warm) or boot (cold) — nothing to do in this isolate.
}

class NoticeCenter {
  NoticeCenter(this._bag);

  final SessionBag _bag;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fm;
  String? _token;
  bool _ready = false;

  /// Live (warm) push link delivery — loaded straight into the WebView.
  void Function(String link)? onLink;

  /// Fired when FCM rotates the token → re-post the gate body.
  void Function(String token)? onTokenSpin;

  String? get token => _token;

  Future<void> spinUp() async {
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_bgSink);

      await _wireLocal();

      _token = await _fm!.getToken();
      _fm!.onTokenRefresh.listen((String t) {
        _token = t;
        onTokenSpin?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onFore);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarm);

      final RemoteMessage? initial = await _fm!.getInitialMessage();
      if (initial != null) _onCold(initial);

      _ready = true;
    } catch (_) {
      // Firebase not configured — push stays dormant, app continues.
    }
  }

  Future<void> _wireLocal() async {
    const AndroidInitializationSettings android =
        AndroidInitializationSettings(_smallIcon);
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        final String? payload = r.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final Map<String, dynamic> data =
              jsonDecode(payload) as Map<String, dynamic>;
          final String? link = data['url'] as String?;
          if (link != null && link.isNotEmpty) onLink?.call(link);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? andr =
          _local.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await andr?.createNotificationChannel(
        const AndroidNotificationChannel(
          kBellChannelId,
          kBellChannelName,
          description: 'Updates and offers',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Asks for notification permission (Android 13+ system dialog).
  /// Records an OS-denied flag so the invite screen never loops back.
  Future<bool> askPermission() async {
    if (_fm == null) return false;
    final NotificationSettings s = await _fm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final AuthorizationStatus status = s.authorizationStatus;
    final bool granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;

    await _bag.writeNoticeAllowed(granted);
    if (status == AuthorizationStatus.denied) {
      await _bag.markNoticeOsShut();
    }
    return granted;
  }

  void _onFore(RemoteMessage message) async {
    final RemoteNotification? n = message.notification;
    if (n == null || !Platform.isAndroid) return;

    AndroidNotificationDetails? details;
    final String? imageUrl = n.android?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final Uint8List? bytes = await _pullImage(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          kBellChannelId,
          kBellChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _smallIcon,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon: const DrawableResourceAndroidBitmap(
              '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    }

    details ??= const AndroidNotificationDetails(
      kBellChannelId,
      kBellChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: _smallIcon,
    );

    await _local.show(
      id: n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onCold(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      _bag.stashPendingLink(link);
    }
  }

  void _onWarm(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      onLink?.call(link);
    }
  }

  Future<Uint8List?> _pullImage(String url) async {
    try {
      final dynamic res = await coopWire
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes as Uint8List;
    } catch (_) {}
    return null;
  }
}
