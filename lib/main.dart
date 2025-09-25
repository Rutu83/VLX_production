import 'dart:async';

// import 'package:firebase_core/firebase_core.dart'; // Commented out - Firebase not configured
// import 'package:firebase_messaging/firebase_messaging.dart'; // Commented out - Firebase not configured  
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/firebase_optional.dart';
import 'package:vlx_property/screens/splashscreen.dart';
import 'package:vlx_property/store/app_store.dart';
import 'package:vlx_property/utils/notification_service.dart';

// --- Global variables ---
late AppStore appStore;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  // 1. Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // 3. Initialize nb_utils (which initializes SharedPreferences)
  await initialize();

  // 4. Create a SINGLE instance of the AppStore
  appStore = AppStore();

  // 5. THIS IS THE KEY FIX: Call the init() method to load all data from
  // persistent storage into our app's state.
  await appStore.init();

  // 6. Firebase initialization commented out - Firebase not configured
  // try {
  //   await Firebase.initializeApp();
  //   
  //   // 7. Set up notifications and other services
  //   await setupFlutterNotifications();
  //   await NotificationService().init();

  //   // 8. Get and save the FCM token
  //   try {
  //     String? token = await FirebaseMessaging.instance.getToken();
  //     log("🔔🔔🔔 FCM TOKEN: $token 🔔🔔🔔");
  //     // The AppStore now handles saving this persistently
  //     await appStore.setFcmToken(token);
  //   } catch (e) {
  //     log("Error getting FCM token: $e");
  //   }

  //   // 9. Set up listeners
  //   FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  //     debugPrint('Foreground message received: ${message.notification?.title}');
  //     if (message.notification != null) {
  //       // Show a local notification if needed (your setupFlutterNotifications already does this)
  //     }
  //     appStore.fetchUnreadCount(); // Update badge count
  //   });
  //   
  //   log("✅ Firebase initialized successfully");
  // } catch (e) {
  //   log("⚠️ Firebase initialization failed: $e");
  //   log("App will continue without Firebase features");
  // }

  // 10. Run the app
  runApp(const MyApp());
}

// Firebase notifications setup commented out - Firebase not configured
// Future<void> setupFlutterNotifications() async {
//   try {
//     FirebaseMessaging messaging = FirebaseMessaging.instance;
//   // Request permission on iOS
//   NotificationSettings settings = await messaging.requestPermission(
//     alert: true,
//     announcement: false,
//     badge: true,
//     sound: true,
//   );
//   // Configure local notifications for background handling
//   FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//       FlutterLocalNotificationsPlugin();

//   const AndroidInitializationSettings initializationSettingsAndroid =
//       AndroidInitializationSettings('@mipmap/ic_launcher');
//   const    DarwinInitializationSettings iosInitialisationSetting=DarwinInitializationSettings();

//   const InitializationSettings initializationSettings = InitializationSettings(
//     android: initializationSettingsAndroid,
//     iOS: iosInitialisationSetting
//   );

//   await flutterLocalNotificationsPlugin.initialize(initializationSettings);

//   FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

//   // Create Android notification channel for foreground notifications
//   const AndroidNotificationChannel channel = AndroidNotificationChannel(
//     'high_importance_channel', // ID
//     'High Importance Notifications', // Name
//     description:
//         'This channel is used for important notifications.', // Description
//     importance: Importance.high,
//   );

//   // await flutterLocalNotificationsPlugin
//   //     .resolvePlatformSpecificImplementation<
//   //         AndroidFlutterLocalNotificationsPlugin>()
//   //     ?.createNotificationChannel(channel);

//   FirebaseMessaging.onMessage.listen((RemoteMessage message) {
//     print('Received a message in the foreground: ${message.messageId}');
//     RemoteNotification? notification = message.notification;
//     AndroidNotification? android = message.notification?.android;

//     if (notification != null && android != null) {
//       flutterLocalNotificationsPlugin.show(
//         notification.hashCode,
//         notification.title,
//         notification.body,
//         NotificationDetails(
//           android: AndroidNotificationDetails(
//             channel.id,
//             channel.name,
//             channelDescription: channel.description,
//             icon: android.smallIcon,
//           ),
//         ),
//       );
//     }
//   });

//   FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
//     print('Notification clicked: ${message.data}');
//     // Handle what happens when the user clicks the notification
//     // You can navigate to a specific screen if needed
//   });
//   } catch (e) {
//     log("⚠️ Firebase messaging setup failed: $e");
//   }
// }

// Firebase background message handler commented out - Firebase not configured
// Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
//   try {
//     await Firebase.initializeApp();
//     print('Handling a background message: ${message.messageId}');
//   } catch (e) {
//     print('Error in background handler: $e');
//   }
// }

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      // Set minTextAdapt to true to ensure text still scales slightly on very small screens,
      // while the builder below will prevent system font scaling.
      minTextAdapt: true,
      splitScreenMode: true,
      // Use the builder to override system text scaling
      builder: (context, child) {
        // START OF NEW CODE
        // This builder function will be called for the entire app.
        // We wrap the app in a `MediaQuery` to override system text settings.
        return MaterialApp(
          // The builder for MaterialApp is where we override text scale factor
          builder: (context, widget) {
            final mediaQueryData = MediaQuery.of(context);
            // We create a new MediaQuery with a fixed text scale factor.
            final constrainedTextScale = mediaQueryData.copyWith(
              // This line locks the font scaling to 1.0, ignoring system settings.
              // `textScaler` is the modern property for `textScaleFactor`.
              textScaler: const TextScaler.linear(1.0),
              // This line prevents the system's "Bold Text" accessibility setting from affecting your app.
              boldText: false,
            );
            // We return a new MediaQuery with the overridden data.
            return MediaQuery(
              data: constrainedTextScale,
              child: widget!,
            );
          },
          navigatorKey: navigatorKey,
          // END OF NEW CODE
          title: 'VLX',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            primarySwatch: Colors.blue,
            scaffoldBackgroundColor: Colors.white,
            cardColor: Colors.white,
            dialogBackgroundColor: Colors.white,
            visualDensity: VisualDensity.adaptivePlatformDensity,
            popupMenuTheme: const PopupMenuThemeData(
              color: Colors.white,
            ),
            // This is correct for setting the default font family for the entire app.
            textTheme: GoogleFonts.robotoTextTheme(Theme.of(context).textTheme),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
