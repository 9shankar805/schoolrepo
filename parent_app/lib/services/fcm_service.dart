import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

/// Top-level background handler required by firebase_messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FcmService {
  static bool _initialized = false;
  static String? _currentToken;
  static final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();

  static Stream<RemoteMessage> get onForegroundMessage => _foregroundController.stream;
  static String? get currentToken => _currentToken;

  static String get _platform {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.android:
      default:
        return 'android';
    }
  }

  /// Safely initializes Firebase & FCM. If google-services.json / GoogleService-Info.plist
  /// is not yet configured, it fails gracefully without crashing the app.
  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _initialized = true;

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

      _currentToken = await messaging.getToken();
      if (_currentToken != null && ApiService.token != null) {
        await ApiService.registerDeviceToken(_currentToken!, _platform);
      }

      messaging.onTokenRefresh.listen((newToken) async {
        _currentToken = newToken;
        if (ApiService.token != null) {
          await ApiService.registerDeviceToken(newToken, _platform);
        }
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _foregroundController.add(message);
      });
    } catch (e) {
      debugPrint('[FCM] Init skipped (Firebase config not present): $e');
    }
  }

  /// Registers the current FCM token with the backend after user login.
  static Future<void> syncTokenWithBackend() async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || ApiService.token == null) return;
    try {
      _currentToken ??= await FirebaseMessaging.instance.getToken();
      if (_currentToken != null) {
        await ApiService.registerDeviceToken(_currentToken!, _platform);
      }
    } catch (_) {}
  }
}
