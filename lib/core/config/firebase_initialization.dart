import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:rajasthani_ras/core/config/firebase_config.dart';

Future<bool> initializeFirebaseForCurrentPlatform() async {
  if (Firebase.apps.isNotEmpty) return true;

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (isAndroid) {
    await Firebase.initializeApp();
    return true;
  }

  final options = FirebaseConfig.fromEnvironment();
  if (options == null) return false;

  await Firebase.initializeApp(options: options);
  return true;
}
