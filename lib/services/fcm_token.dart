import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// The one way the app reads its FCM token.
///
/// On iOS, FirebaseMessaging.getToken throws ("apns-token-not-set") until
/// Apple has handed the app its APNs device token, which can take a few
/// seconds after launch or after the permission prompt. Called too early,
/// the device was never registered for push. This waits for the APNs token
/// first; null if it does not come in time, and onTokenRefresh delivers the
/// FCM token later.
class FcmToken {
  FcmToken._();

  static Future<String?> getToken(
      {Duration apnsWait = const Duration(seconds: 5)}) async {
    final messaging = FirebaseMessaging.instance;
    if (!kIsWeb && Platform.isIOS) {
      final deadline = DateTime.now().add(apnsWait);
      while (await messaging.getAPNSToken() == null) {
        if (DateTime.now().isAfter(deadline)) return null;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    return messaging.getToken();
  }
}
