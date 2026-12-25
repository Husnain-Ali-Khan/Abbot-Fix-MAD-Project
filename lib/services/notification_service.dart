import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_bootstrap.dart';

/// Background FCM handler. Must be a top-level function.
/// Runs when a push arrives while the app is in background/killed.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('AbbotFix background push: ${message.notification?.title}');
}

/// Push notifications (FCM) + local incoming-request alerts.
///
/// Incoming request behaviour (locked flow): high-priority alert with
/// sound and vibration, repeated reminders during the 3-minute window,
/// tapping opens the accept/reject screen. Guaranteed continuous
/// ringing when the app is completely killed is NOT promised -
/// Android/iOS restrict that, especially on iOS.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// Repeating alert timer (every 2 s) while a request waits.
  Timer? _repeatTimer;
  int _repeatCount = 0;

  /// How often the incoming-request alert repeats. Flutter alone
  /// cannot do true phone-call-style continuous ringing — that needs
  /// a native/call plugin — so a loud high-priority notification
  /// with sound every 2 seconds is the achievable route here.
  static const Duration repeatInterval = Duration(seconds: 2);

  /// Rotating notification IDs so each repeat sounds/vibrates again
  /// without stacking dozens of notifications in the tray.
  static const int _repeatIdBase = 1000;
  static const int _repeatIdCount = 10;

  static const String _requestChannelId = 'incoming_requests';
  static const String _generalChannelId = 'general';

  /// Called when the user taps a notification. Payload is the booking ID.
  void Function(String? bookingId)? onNotificationTap;

  Future<void> init() async {
    // Local notifications (works even in demo mode).
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );

    // Android 13+ needs runtime permission for notifications.
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    // Full-screen intent permission (Android 14+) for incoming requests.
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestFullScreenIntentPermission();

    // FCM push - only when Firebase is configured.
    if (FirebaseBootstrap.isReady) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification != null) {
          showGeneral(
            title: notification.title ?? 'AbbotFix',
            body: notification.body ?? '',
            payload: message.data['bookingId'] as String?,
          );
        }
      });
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        onNotificationTap?.call(message.data['bookingId'] as String?);
      });
    }
  }

  /// The provider's FCM token, saved in Firestore so the backend/other
  /// phones can push booking requests to him. Null in demo mode.
  Future<String?> fcmToken() async {
    if (!FirebaseBootstrap.isReady) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  /// Starts the insistent alert: a loud high-priority notification
  /// with sound every 2 seconds until [stopRepeatingRequestAlert] /
  /// [cancelRequestAlerts] is called (accept, reject or timeout).
  /// Safe to call twice — the old timer is replaced, never doubled.
  void startRepeatingRequestAlert({
    required String bookingId,
    required String serviceName,
    required String area,
    required int visitingCharges,
  }) {
    _repeatTimer?.cancel();
    _repeatCount = 0;
    void fire() {
      _repeatCount++;
      showIncomingRequest(
        bookingId: bookingId,
        serviceName: serviceName,
        area: area,
        visitingCharges: visitingCharges,
        reminderNumber: _repeatCount % _repeatIdCount,
      );
    }

    fire(); // first alert immediately
    _repeatTimer = Timer.periodic(repeatInterval, (_) => fire());
  }

  /// Stops the repeating alert (accept / reject / timeout).
  Future<void> stopRepeatingRequestAlert() async {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    await cancelRequestAlerts();
  }

  /// Loud incoming-request alert for the provider.
  /// [reminderNumber] 0 = first alert, 1/2 = reminders inside the
  /// 3-minute window. Each reminder uses a new notification ID so the
  /// phone sounds/vibrates again.
  Future<void> showIncomingRequest({
    required String bookingId,
    required String serviceName,
    required String area,
    required int visitingCharges,
    int reminderNumber = 0,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _requestChannelId,
      'Incoming booking requests',
      channelDescription: 'Alerts when a customer sends a booking request',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.call,
      visibility: NotificationVisibility.public,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );
    await _local.show(
      id: 1000 + reminderNumber,
      title: 'New $serviceName request',
      body:
          '$area - visiting charges Rs. $visitingCharges. '
          'Tap to accept or reject within 3 minutes.',
      notificationDetails: const NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: bookingId,
    );
  }

  Future<void> showGeneral({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _generalChannelId,
      'AbbotFix updates',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  /// Clears incoming-request alerts once the provider answers.
  /// Also stops any repeating alert timer.
  Future<void> cancelRequestAlerts() async {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    for (var i = 0; i < _repeatIdCount; i++) {
      await _local.cancel(id: _repeatIdBase + i);
    }
  }
}
