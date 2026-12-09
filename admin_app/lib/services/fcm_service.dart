import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../firebase_options.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  debugPrint('Admin FCM Background message: ${message.messageId}');
}

class FcmService {
  static bool _initialized = false;

  static String get _platformName {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isIOS || Platform.isMacOS) return 'ios';
      if (Platform.isAndroid) return 'android';
    } catch (_) {}
    return 'web';
  }

  static Future<void> init({void Function(RemoteMessage)? onForegroundMessage}) async {
    if (_initialized) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Admin FCM Foreground: ${message.notification?.title}');
        onForegroundMessage?.call(message);
      });

      messaging.onTokenRefresh.listen((newToken) {
        _sendTokenToBackend(newToken);
      });

      await syncToken();
    } catch (e) {
      debugPrint('Admin FcmService init error: $e');
    }
  }

  static Future<void> syncToken() async {
    try {
      final api = ApiService();
      if (!api.isAuthenticated) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendTokenToBackend(token);
      }
    } catch (e) {
      debugPrint('Admin FCM syncToken error: $e');
    }
  }

  static Future<void> _sendTokenToBackend(String token) async {
    try {
      final api = ApiService();
      if (!api.isAuthenticated) return;
      await api.registerPushToken(token, platform: _platformName);
    } catch (e) {
      debugPrint('Admin FCM _sendTokenToBackend error: $e');
    }
  }
}
