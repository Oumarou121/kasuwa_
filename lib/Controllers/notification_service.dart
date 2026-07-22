import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:kasuwa/config/appTheme.dart';

class NotificationService {
  // /// Envoie une notification via la Supabase Function
  // Future<void> sendNotification({
  //   required List<String> tokens,
  //   required String title,
  //   required String message,
  //   required String type,
  // }) async {
  //   if (tokens.isEmpty) return;

  //   final url = Uri.parse(
  //     'https://qexiotynztcmkufdaoxj.supabase.co/functions/v1/bright-function',
  //   );

  //   // 🔹 Ajoute ici ta clé Anon ou Service Role
  //   const supabaseKey =
  //       'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFleGlvdHluenRjbWt1ZmRhb3hqIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MjYxNjk4MywiZXhwIjoyMDY4MTkyOTgzfQ.3hkMjUDt-8tkRhE0Q6h4kBHlHU7DT-A3o1lwi26RCBs';

  //   try {
  //     final response = await http.post(
  //       url,
  //       headers: {
  //         "Content-Type": "application/json",
  //         "Authorization": "Bearer $supabaseKey",
  //       },
  //       body: jsonEncode({
  //         "type": type,
  //         "tokens": tokens,
  //         "title": title,
  //         "message": message,
  //       }),
  //     );

  //     if (response.statusCode == 200) {
  //       debugPrint('Notification envoyée...');
  //     } else {
  //       debugPrint('Erreur ... : ${response.body}');
  //     }
  //   } catch (e) {
  //     debugPrint('Exception lors de l\'envoi de la notification ($type) : $e');
  //   }
  // }

  final _functions = FirebaseFunctions.instance;

  Future<void> sendNotification({
    required List<String> tokens,
    required String title,
    required String message,
    required String type,
  }) async {
    try {
      if (tokens.isEmpty) {
        NotificationExtension.showGetXNotification(
          message: "⚠️ Aucun token trouvé, envoi annulé",
          type: NotificationType.error,
        );
        return;
      }

      final callable = _functions.httpsCallable('sendNotification');
      final result = await callable.call({
        "tokens": List<String>.from(tokens),
        "title": title,
        "message": message,
        "image": '',
        "type": type,
      });

      final data = result.data as Map<String, dynamic>;

      if (data["success"] == true) {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Notification envoyée ✅",
          type: NotificationType.success,
        );
      } else {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Erreur lors de l’envoi",
          type: NotificationType.error,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: "Erreur inconnue: $e",
        type: NotificationType.error,
      );
    }
  }

  Future<void> sendPush({
    required List<String> tokens,
    required String title,
    required String message,
    String image = '',
    required String type,
  }) async {
    try {
      if (tokens.isEmpty) {
        debugPrint("Aucun token trouvé, envoi annulé");
        return;
      }

      final callable = _functions.httpsCallable('sendNotification');
      final result = await callable.call({
        "tokens": List<String>.from(tokens),
        "title": title,
        "message": message,
        "image": image,
        "type": type,
      });

      final data = result.data as Map<String, dynamic>;

      if (data["success"] == true) {
        debugPrint("Notification envoyée");
      } else {
        debugPrint("Erreur lors de l’envoi");
      }
    } catch (e) {
      debugPrint("Erreur inconnue: $e");
    }
  }

  static void showNotification({
    required BuildContext context,
    required String message,
    required NotificationType type,
    String? actionLabel,
    VoidCallback? onAction,
    bool closeNavigation = false,
    int durationSeconds = 3,
  }) {
    final theme = Theme.of(context);

    Color backgroundColor;
    IconData icon;

    switch (type) {
      case NotificationType.success:
        backgroundColor = Colors.green.shade700;
        icon = Icons.check_circle;
        break;
      case NotificationType.error:
        backgroundColor = Colors.red.shade700;
        icon = Icons.error;
        break;
      case NotificationType.warning:
        backgroundColor = Colors.orange.shade700;
        icon = Icons.warning;
        break;
      case NotificationType.info:
        backgroundColor = theme.primaryColor;
        icon = Icons.info;
        break;
    }

    final snackBar = SnackBar(
      backgroundColor: backgroundColor,
      content: Row(
        children: [
          Icon(icon, color: textPrimaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                color: textPrimaryColor,
              ),
            ),
          ),
        ],
      ),
      duration: Duration(seconds: durationSeconds),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      action: actionLabel != null
          ? SnackBarAction(
              label: actionLabel,
              textColor: textPrimaryColor,
              onPressed: () {
                if (closeNavigation) {
                  Navigator.of(context).pop();
                }
                onAction?.call();
              },
            )
          : null,
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  static void dismissAllNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
  }
}

enum NotificationType { success, error, warning, info }

extension NotificationExtension on NotificationService {
  static void showGetXNotification({
    required String message,
    required NotificationType type,
    String? actionLabel,
    VoidCallback? onAction,
    bool closeNavigation = false,
    int durationSeconds = 3,
  }) {
    Color getBackgroundColor(NotificationType type) {
      switch (type) {
        case NotificationType.success:
          return Colors.green.shade700;
        case NotificationType.error:
          return Colors.red.shade700;
        case NotificationType.warning:
          return Colors.orange.shade700;
        case NotificationType.info:
          return Get.theme.primaryColor;
      }
    }

    String getTitle(NotificationType type) {
      switch (type) {
        case NotificationType.success:
          return tr('success');
        case NotificationType.error:
          return tr('error');
        case NotificationType.warning:
          return tr('warning');
        case NotificationType.info:
          return tr('info');
      }
    }

    IconData getIcon(NotificationType type) {
      switch (type) {
        case NotificationType.success:
          return Icons.check_circle;
        case NotificationType.error:
          return Icons.error;
        case NotificationType.warning:
          return Icons.warning;
        case NotificationType.info:
          return Icons.info;
      }
    }

    Get.snackbar(
      getTitle(type),
      message,
      titleText: Text(
        getTitle(type),
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold,
          color: textPrimaryColor,
        ),
      ),
      messageText: Text(
        message,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w400,
          color: textPrimaryColor,
        ),
      ),
      margin: EdgeInsets.all(15),
      backgroundColor: getBackgroundColor(type),
      colorText: textPrimaryColor,
      icon: Icon(getIcon(type), color: textPrimaryColor),
      shouldIconPulse: true,
      barBlur: 10,
      isDismissible: true,
      duration: Duration(seconds: durationSeconds),
      mainButton: actionLabel != null
          ? TextButton(
              onPressed: () {
                if (closeNavigation) Get.back();
                onAction?.call();
              },
              child: Text(
                actionLabel,
                style: TextStyle(color: textPrimaryColor),
              ),
            )
          : null,
    );
  }
}
