// lib/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  // Singleton pattern to ensure only one instance of the service
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Initialization settings for Android.
    // '@mipmap/ic_launcher' should be replaced with your app icon's name in drawable.
    // E.g., if your icon is res/drawable/app_icon.png, use 'app_icon'.
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Initialization settings for iOS
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initializationSettings);
  }

  Future<void> showWelcomeNotification() async {
    // Notification details for Android
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'welcome_channel', // A unique channel ID
      'Welcome Notifications', // A channel name
      channelDescription:
          'Channel for welcome notifications after registration',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher', // Same icon as in initialization
      largeIcon:
          DrawableResourceAndroidBitmap('@mipmap/ic_launcher'), // Larger icon
      styleInformation: BigTextStyleInformation(
        'Thank you for joining our community. We are excited to have you on board!',
        htmlFormatBigText: true,
        contentTitle: '<b>Welcome to VLX Property!</b> 🎉',
        htmlFormatContentTitle: true,
      ),
    );

    // Notification details for iOS
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Show the notification
    await _notificationsPlugin.show(
      0, // Notification ID
      'Welcome to VLX Property! 🎉', // Title
      'Thank you for joining our community. We are excited to have you on board!', // Body
      notificationDetails,
    );
  }

  // --- MODIFICATION START ---
  // New method for sending generic notifications
  Future<void> showSimpleNotification({
    required int id,
    required String title,
    required String body,
    String? payload, // Optional: for handling tap events
  }) async {
    // Notification details for Android
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'general_channel', // A unique channel ID
      'General Notifications', // A channel name
      channelDescription: 'Channel for general app notifications',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker', // Text that appears in the status bar
      styleInformation: BigTextStyleInformation(''), // For multi-line text
    );

    // Notification details for iOS
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }
// --- MODIFICATION END ---
}
