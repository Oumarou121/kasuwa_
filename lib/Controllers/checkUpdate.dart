import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Controllers/databaseConfig.dart';
import 'package:kasuwa/Models/configuration.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

class ForceUpdateScreen extends StatelessWidget {
  final String message;
  final VoidCallback onUpdatePressed;

  const ForceUpdateScreen({
    super.key,
    required this.message,
    required this.onUpdatePressed,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkColor,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.system_update_alt_rounded,
                  size: 60,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 40),

              Text(
                'Mise à jour requise',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: textSecondaryColor,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onUpdatePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: textPrimaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Text(
                    'Mettre à jour maintenant',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: textPrimaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ForceUpdateChecker {
  static Future<bool> checkForUpdate() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('configuration')
          .get();

      if (!doc.exists) return false;
      if (kIsWeb) return false;

      final data = doc.data()!;
      final bool forceUpdate = data['force_update'] ?? false;

      if (!forceUpdate) return false;

      final String latestVersion = Platform.isAndroid
          ? (data['android_latest_version'] ?? '1.0.0')
          : (data['ios_latest_version'] ?? '1.0.0');

      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      return _isVersionLower(currentVersion, latestVersion);
    } catch (e) {
      print('Erreur lors de la vérification de mise à jour: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getUpdateConfig() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('configuration')
          .get();

      if (!doc.exists) return null;
      return doc.data();
    } catch (e) {
      print('Erreur lors de la récupération de la config: $e');
      return null;
    }
  }

  static bool _isVersionLower(String current, String latest) {
    try {
      List<int> c = current.split('.').map(int.parse).toList();
      List<int> l = latest.split('.').map(int.parse).toList();

      int maxLength = c.length > l.length ? c.length : l.length;

      for (int i = 0; i < maxLength; i++) {
        int currentPart = i < c.length ? c[i] : 0;
        int latestPart = i < l.length ? l[i] : 0;

        if (currentPart < latestPart) return true;
        if (currentPart > latestPart) return false;
      }
      return false;
    } catch (e) {
      print('Erreur lors de la comparaison de versions: $e');
      return false;
    }
  }

  static Future<void> openStore(BuildContext context) async {
    final String url = Platform.isAndroid
        ? "https://play.google.com/store/apps/details?id=com.nexis.kasuwa"
        : "https://apps.apple.com/app/6752249398";

    final uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Impossible d\'ouvrir le store';
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur: $e',
              style: TextStyle(color: textPrimaryColor),
            ),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }
}

class AppWithForceUpdate extends StatelessWidget {
  final Widget child;

  const AppWithForceUpdate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Configuration>(
      stream: ConfigService().streamConfig,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: darkColor,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  const SizedBox(height: 20),
                  Text(
                    'Vérification des mises à jour...',
                    style: TextStyle(color: textSecondaryColor),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return child;
        }

        if (!snapshot.hasData) {
          return child;
        }

        return FutureBuilder<bool>(
          future: ForceUpdateChecker.checkForUpdate(),
          builder: (context, updateSnapshot) {
            if (updateSnapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: darkColor,
                body: Center(
                  child: CircularProgressIndicator(color: primaryColor),
                ),
              );
            }

            final needsUpdate = updateSnapshot.data ?? false;

            if (needsUpdate) {
              final data = snapshot.data;
              final message =
                  data?.updateMessage ??
                  'Une nouvelle version est disponible. Veuillez mettre à jour pour continuer.';

              return ForceUpdateScreen(
                message: message,
                onUpdatePressed: () => ForceUpdateChecker.openStore(context),
              );
            }

            return child;
          },
        );
      },
    );
  }
}
