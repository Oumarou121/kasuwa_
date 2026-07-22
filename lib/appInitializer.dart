import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kasuwa/MyApp.dart';
import 'package:kasuwa/Views/components/loading.dart';
import 'package:provider/provider.dart';
import 'package:get/get.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/theme_provider.dart';
import 'package:kasuwa/Views/mainScreen.dart';

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("📩 Message reçu en arrière-plan: ${message.notification?.title}");
}

class NotificationStream {
  static final NotificationStream _instance = NotificationStream._internal();
  final StreamController<RemoteMessage> _controller =
      StreamController.broadcast();

  factory NotificationStream() => _instance;
  NotificationStream._internal();

  Stream<RemoteMessage> get stream => _controller.stream;

  void add(RemoteMessage message) {
    if (!_controller.isClosed) _controller.add(message);
  }

  void dispose() => _controller.close();
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  ThemeProvider themeProvider = ThemeProvider();
  bool initialized = false;

  @override
  void initState() {
    super.initState();
    initializeApp();
  }

  @override
  void dispose() {
    NotificationStream().dispose();
    super.dispose();
  }

  // Future<void> _firebaseMessagingBackgroundHandler(
  //   RemoteMessage message,
  // ) async {
  //   debugPrint("Message reçu en arrière-plan: ${message.notification?.title}");
  // }

  Future<void> requestPermission() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: true,
          sound: true,
        );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('Permission accordée ✅');
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      debugPrint('Permission provisoire ⚠️');
    } else {
      debugPrint('Permission refusée ❌');
    }
  }

  Future<void> checkTokens() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    try {
      String? fcmToken;

      if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        String? apnsToken = await messaging.getAPNSToken();
        debugPrint("🍏 APNs Token: $apnsToken");

        fcmToken = await messaging.getToken().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            debugPrint("⏱ Timeout getToken");
            return null;
          },
        );
      } else {
        fcmToken = await messaging.getToken().timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            debugPrint("⏱ Timeout getToken");
            return null;
          },
        );
      }

      debugPrint("🔥 FCM Token: $fcmToken");

      messaging.onTokenRefresh.listen((newToken) {
        debugPrint("🔄 Token refreshed: $newToken");
      });

      if (fcmToken == null) {
        debugPrint(
          "⚠️ FCM Token toujours null, vérifier permissions et connexion réseau.",
        );
      }
    } catch (e) {
      debugPrint("Erreur checkTokens: $e");
    }
  }

  Future<void> initializeApp() async {
    try {
      FirebaseMessaging.onMessage.listen((message) {
        NotificationStream().add(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        String type = message.data['type'];
        if (Get.currentRoute == '/MainScreen') {
          MainScreenController.instance.changeIndex((type == "admin") ? 2 : 3);
        } else {
          Get.offAll(() => MainScreen(initialIndex: (type == "admin") ? 2 : 3));
        }
      });

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      requestPermission();
      await checkTokens();

      final uid = AuthenticationService().getCurrentUserId();
      if (uid != null) {
        await themeProvider.loadSettingsFromFirebase(uid, context);
      } else {
        themeProvider.setTheme('dark');
      }

      AuthenticationService().trackAppOpen();
    } catch (e) {
      debugPrint("Erreur d'initialisation : $e");
    } finally {
      setState(() => initialized = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!initialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: LoadingScreen(isFirst: true),
      );
    }

    return ChangeNotifierProvider.value(
      value: themeProvider,
      child: const MyApp(),
    );
  }
}
