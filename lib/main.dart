import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:rajasthani_ras/app/rajasthani_ras_app.dart';
import 'package:rajasthani_ras/core/analytics/app_analytics.dart';
import 'package:rajasthani_ras/core/config/firebase_config.dart';
import 'package:rajasthani_ras/core/config/firebase_initialization.dart';
import 'package:rajasthani_ras/core/database/favorites_database.dart';
import 'package:rajasthani_ras/core/notifications/push_notification_service.dart';
import 'package:rajasthani_ras/features/favorites/data/sembast_favorites_repository.dart';
import 'package:rajasthani_ras/features/idioms/data/firestore_idiom_repository.dart';
import 'package:rajasthani_ras/features/themes/data/firestore_theme_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  try {
    final firebaseInitialized = await initializeFirebaseForCurrentPlatform();
    if (!firebaseInitialized) {
      runApp(const RajasthaniRasApp(configurationMissing: true));
      return;
    }
  } on FirebaseException catch (error) {
    runApp(
      RajasthaniRasApp(
        startupError:
            'Firebase initialization failed: ${error.message ?? error.code}',
      ),
    );
    return;
  }

  final analytics = !kIsWeb || FirebaseConfig.hasWebAnalyticsConfiguration
      ? AppAnalytics(FirebaseAnalytics.instance)
      : null;
  if (isMobile) {
    final crashlytics = FirebaseCrashlytics.instance;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      unawaited(crashlytics.recordError(error, stackTrace, fatal: true));
      return true;
    };
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  final showAds = isMobile && !kReleaseMode;
  if (showAds) {
    try {
      await MobileAds.instance.initialize();
    } on PlatformException catch (error) {
      debugPrint('Google Mobile Ads initialization failed: ${error.message}');
    }
  }

  final database = await FavoritesDatabase.open();
  final firestore = FirebaseFirestore.instance;

  runApp(
    RajasthaniRasApp(
      idiomRepository: FirestoreIdiomRepository(firestore),
      favoritesRepository: SembastFavoritesRepository(database.database),
      themeRepository: FirestoreThemeRepository(firestore),
      analytics: analytics,
      showAds: showAds,
    ),
  );

  if (isMobile && analytics != null) {
    final notifications = PushNotificationService(analytics);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(notifications.initialize());
    });
  }
}
