import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../firebase_options.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  debugPrint('Parent/Student FCM Background message: ${message.messageId}');
}

class FcmService {
  static bool _initialized = false;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _highImportanceChannel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'School Alerts & Updates',
    description: 'Notifications for billing, attendance, bus, exams, and messages.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static String get _platformName {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isIOS || Platform.isMacOS) return 'ios';
      if (Platform.isAndroid) return 'android';
    } catch (_) {}
    return 'web';
  }

  static Future<void> _initLocalNotifications() async {
    if (kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
      await _localNotifications.initialize(initSettings);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_highImportanceChannel);
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Local notifications init error: $e');
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (kIsWeb) return;
    final title = message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    try {
      await _localNotifications.show(
        message.hashCode,
        title ?? 'School Notification',
        body ?? '',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _highImportanceChannel.id,
            _highImportanceChannel.name,
            channelDescription: _highImportanceChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/launcher_icon',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Foreground local notification show error: $e');
    }
  }

  static Future<void> init({void Function(RemoteMessage)? onForegroundMessage}) async {
    if (_initialized) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _initLocalNotifications();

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
        debugPrint('Parent/Student FCM Foreground: ${message.notification?.title}');
        if (Platform.isAndroid) {
          _showForegroundNotification(message);
        }
        onForegroundMessage?.call(message);
      });

      messaging.onTokenRefresh.listen((newToken) {
        _sendTokenToBackend(newToken);
      });

      await syncToken();
    } catch (e) {
      debugPrint('Parent/Student FcmService init error: $e');
    }
  }

  static Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;

  static Future<void> syncTokenWithBackend() => syncToken();

  static Future<void> syncToken() async {
    try {
      if (ApiService.token == null || ApiService.token!.isEmpty) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendTokenToBackend(token);
      }
    } catch (e) {
      debugPrint('Parent/Student FCM syncToken error: $e');
    }
  }

  static Future<void> _sendTokenToBackend(String token) async {
    try {
      if (ApiService.token == null || ApiService.token!.isEmpty) return;
      await ApiService.registerDeviceToken(token, _platformName);
    } catch (e) {
      debugPrint('Parent/Student FCM _sendTokenToBackend error: $e');
    }
  }
}
