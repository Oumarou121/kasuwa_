import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Controllers/cacheManager.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/deviceService.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthenticationService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final storage = const FlutterSecureStorage();
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  AppUser? _userFromFirebase(User? user) {
    return user != null ? AppUser(user.uid) : null;
  }

  String? getCurrentUserId() {
    final user = _auth.currentUser;
    if (user != null) {
      return user.uid;
    }
    return null;
  }

  Stream<AppUser?> get user {
    return _auth.authStateChanges().map(_userFromFirebase);
  }

  Future<void> updateTokens(String userId) async {
    try {
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      String? fcmToken = await messaging.getToken();

      try {
        String? apnsToken = await messaging.getAPNSToken();
        debugPrint('APNs token: $apnsToken');
      } catch (e) {
        debugPrint('Erreur APNs (non bloquante): $e');
      }

      if (fcmToken != null) {
        await FirebaseFirestore.instance.collection('users').doc(userId).update(
          {'fcmToken': fcmToken},
        );
      }

      messaging.onTokenRefresh.listen((newToken) async {
        await FirebaseFirestore.instance.collection('users').doc(userId).update(
          {'fcmToken': newToken},
        );
      });
    } catch (e) {
      debugPrint('Erreur Firebase Messaging (non bloquante): $e');
      NotificationExtension.showGetXNotification(
        message: 'Problème avec les notifications (optionnel)',
        type: NotificationType.warning,
      );
    }
  }

  Future<String?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim();

      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = result.user;
      if (user == null) return 'Échec de la connexion.';

      await storage.write(key: 'email', value: cleanEmail);
      await storage.write(key: 'password', value: password);

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        await _auth.signOut();
        return 'Compte introuvable dans la base de données.';
      }

      trackAppOpen();

      await updateTokens(user.uid);

      final data = doc.data()!;
      var allowBiometricValue = data['settings']['allowBiometric'];
      bool allowBiometric = (allowBiometricValue is bool)
          ? allowBiometricValue
          : allowBiometricValue.toString().toLowerCase() == 'true';

      await storage.write(
        key: 'allowBiometric',
        value: allowBiometric.toString(),
      );

      return null;
    } on FirebaseAuthException catch (e) {
      return getErrorMessage(e.code);
    } catch (exception) {
      return 'Erreur inattendue : ${exception.toString()}';
    }
  }

  Future<String?> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
    required String marketPhoneNumber,
    required String marketName,
    required String localization,
    required String role,
    required String description,
    required List<dynamic> ids,
    required dynamic logo,
    required dynamic previewImage,
    required String category,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      User? user = result.user;
      if (user == null) return "Erreur lors de la création du compte.";

      await DatabaseService(user.uid).saveUser(
        name: name,
        email: email,
        phoneNumber: phoneNumber,
        marketName: marketName,
        localization: localization,
        role: role,
        description: description,
        ids: ids,
        logo: logo,
        previewImage: previewImage,
        category: category,
        marketPhoneNumber: marketPhoneNumber,
        fcmToken: '',
      );

      await updateTokens(user.uid);

      trackAppOpen();
      await storage.write(key: 'email', value: email.trim());
      await storage.write(key: 'password', value: password);
      await storage.write(key: 'allowBiometric', value: "true");

      return null;
    } on FirebaseAuthException catch (e) {
      return getErrorMessage(e.code);
    } catch (exception) {
      return "Erreur inattendue : ${exception.toString()}";
    }
  }

  Future<String?> resetPassword({required String email}) async {
    try {
      final cleanEmail = email.trim();

      if (cleanEmail.isEmpty) {
        return "Veuillez entrer une adresse email.";
      }

      FirebaseAuth.instance.setLanguageCode("fr");
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          return "L’adresse email n’est pas valide.";
        case 'user-not-found':
          return "Aucun compte trouvé avec cet email.";
        case 'missing-android-pkg-name':
        case 'missing-continue-uri':
        case 'missing-ios-bundle-id':
          return "Problème de configuration du lien de réinitialisation.";
        default:
          return "Une erreur est survenue. Veuillez réessayer.";
      }
    } catch (e) {
      debugPrint("Erreur resetPassword: $e");
      return "Erreur inattendue. Veuillez réessayer.";
    }
  }

  Future<void> signOut() async {
    try {
      CacheManager.instance.clearUserCache(getCurrentUserId() ?? '');
      return await _auth.signOut();
    } catch (exception) {
      debugPrint(exception.toString());
    }
  }

  Future<void> deleteAccountWithData(String password) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: password,
        );

        await user.reauthenticateWithCredential(credential);
        await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .delete();
        await user.delete();
        await storage.write(key: 'allowBiometric', value: "false");
        CacheManager.instance.clearAllCaches();
        debugPrint("Compte et données supprimés.");
      }
    } catch (e) {
      debugPrint("Erreur : $e");
    }
  }

  String getErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'L’adresse email saisie est invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'user-not-found':
        return 'Aucun utilisateur trouvé avec cet email.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'network-request-failed':
        return 'Problème de connexion Internet.';
      case 'email-already-in-use':
        return 'Cet email est déjà utilisé.';
      case 'weak-password':
        return 'Le mot de passe est trop faible.';
      case 'operation-not-allowed':
        return 'Connexion par email non activée.';
      case 'invalid-credential':
        return 'Identifiants incorrects ou expirés.';
      default:
        return 'Une erreur est survenue. Veuillez réessayer.';
    }
  }

  void trackAppOpen() async {
    if (!kReleaseMode) return;
    final db = FirebaseFirestore.instance;
    final currentUser = FirebaseAuth.instance.currentUser;
    final deviceInfo = await DeviceService.getDeviceId();
    final userId = currentUser?.uid ?? deviceInfo;

    final deviceDocRef = db.collection('app_users').doc(deviceInfo);
    final deviceDocSnapshot = await deviceDocRef.get();

    if (deviceDocSnapshot.exists && currentUser != null) {
      await deviceDocRef.delete();
    }

    if (currentUser != null) {
      await DatabaseService(
        currentUser.uid,
      ).updateUserSetting('lastLogin', DateTime.now().toIso8601String());
    }

    await db.collection('app_users').doc(userId).set({
      'lastOpened': DateTime.now(),
      'isGuest': currentUser == null,
    }, SetOptions(merge: true));
  }
}
