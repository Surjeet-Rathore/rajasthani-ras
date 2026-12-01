import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:rajasthani_ras/core/analytics/app_analytics.dart';
import 'package:rajasthani_ras/core/config/firebase_initialization.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialized = await initializeFirebaseForCurrentPlatform();
  if (!initialized) {
    throw StateError('Firebase configuration is required for background push.');
  }

  await AppAnalytics(
    FirebaseAnalytics.instance,
  ).logNotification(action: 'received_background', tag: _messageTag(message));
}

String? _messageTag(RemoteMessage message) => message.data['tag']?.toString();

class PushNotificationService {
  PushNotificationService(this._analytics);

  static const _topic = 'all_users';
  static const _channelId = 'sayings_updates';
  static const _channelName = 'Sayings updates';

  final AppAnalytics _analytics;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          unawaited(
            _analytics.logNotification(action: 'opened', tag: response.payload),
          );
        },
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              _channelName,
              description: 'Notifications about new sayings.',
              importance: Importance.high,
            ),
          );

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      FirebaseMessaging.onMessage.listen(
        _onForegroundMessage,
        onError: _recordMessagingError,
      );
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => unawaited(
          _analytics.logNotification(
            action: 'opened',
            tag: _messageTag(message),
          ),
        ),
        onError: _recordMessagingError,
      );

      final localLaunch = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (localLaunch?.didNotificationLaunchApp == true) {
        unawaited(
          _analytics.logNotification(
            action: 'opened',
            tag: localLaunch?.notificationResponse?.payload,
          ),
        );
      }

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        unawaited(
          _analytics.logNotification(
            action: 'opened',
            tag: _messageTag(initialMessage),
          ),
        );
      }

      final settings = await _messaging.requestPermission();
      final canReceiveNotifications =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (canReceiveNotifications) {
        await _messaging.subscribeToTopic(_topic);
      }
    } on FirebaseException catch (error, stackTrace) {
      await _recordMessagingError(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      await _recordMessagingError(error, stackTrace);
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    unawaited(
      _analytics.logNotification(action: 'received', tag: _messageTag(message)),
    );

    if (defaultTargetPlatform != TargetPlatform.android) return;
    final notification = message.notification;
    if (notification == null) return;

    try {
      await _localNotifications.show(
        id:
            message.messageId?.hashCode ??
            DateTime.now().millisecondsSinceEpoch,
        title: notification.title,
        body: notification.body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Notifications about new sayings.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        payload: _messageTag(message),
      );
    } on PlatformException catch (error, stackTrace) {
      await _recordMessagingError(error, stackTrace);
    }
  }

  Future<void> _recordMessagingError(Object error, StackTrace stackTrace) {
    debugPrint('Firebase Messaging failed: $error');
    return FirebaseCrashlytics.instance.recordError(
      error,
      stackTrace,
      reason: 'Firebase Messaging operation failed',
    );
  }
}
