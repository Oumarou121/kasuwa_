import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:kasuwa/appInitializer.dart';
import 'package:kasuwa/firebase_options.dart';
import 'package:kasuwa/Views/appCheck.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (kReleaseMode) {
        debugPrint = (String? message, {int? wrapWidth}) {};
      }

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);

      await EasyLocalization.ensureInitialized();

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      FirebaseAnalytics.instance;

      await activateAppCheck();

      runApp(
        EasyLocalization(
          supportedLocales: const [
            Locale('en'),
            Locale('fr'),
            Locale('hu'),
            Locale('ar'),
          ],
          path: 'assets/langs',
          fallbackLocale: const Locale('fr'),
          saveLocale: true,
          child: const AppInitializer(),
        ),
      );
    },
    (error, stackTrace) {
      debugPrint('Caught error: $error');
    },
  );
}
