import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

Future<void> activateAppCheck() async {
  if (kReleaseMode) {
    // ✅ Production
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.playIntegrity,
      appleProvider: AppleProvider.appAttest,
      webProvider: ReCaptchaV3Provider(
        "6Lfu1uYrAAAAAIh6HTGMs7OYDmgoNXeb4ob3KuEH",
      ),
    );
  } else {
    // 🛠 Développement / debug
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.debug,
      appleProvider: AppleProvider.debug,
      webProvider: ReCaptchaV3Provider("56A31889-DD60-40CF-8641-9FE2EEF9B13E"),
    );

    FirebaseAppCheck.instance.onTokenChange.listen((token) {
      debugPrint("🟢 App Check Debug Token: $token");
    });
  }
}
