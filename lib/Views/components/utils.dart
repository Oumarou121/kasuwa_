import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';

void showDialogConfirm({
  required BuildContext context,
  required BuildContext? contextParent,
  required Future<void> Function() action1,
  required VoidCallback action2,
  required String msg,
  bool isAlert = false,
}) {
  bool isLoading = false;
  final screenWidth = MediaQuery.of(context).size.width;
  final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (context) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalStateDialog) {
            return PopScope(
              canPop: !isLoading,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && isLoading) {
                  NotificationExtension.showGetXNotification(
                    message: tr('please_wait_sending'),
                    type: NotificationType.warning,
                  );
                }
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: dialogWidth),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: const Color(0xFF0C1E2C),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Iconsax.info_circle,
                        size: 40,
                        color: isAlert ? Colors.red : const Color(0xFF77CAF2),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('confirm_title'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        msg,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(color: textPrimaryColor),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      if (!isLoading) {
                                        Navigator.pop(context);
                                      }
                                    },
                              child: Text(tr('cancel')),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isAlert
                                    ? Colors.red
                                    : const Color(0xFF77CAF2),
                              ),
                              onPressed: isLoading
                                  ? null
                                  : () async {
                                      setModalStateDialog(
                                        () => isLoading = true,
                                      );

                                      final navigator = Navigator.of(context);
                                      final navigatorParent =
                                          contextParent != null
                                          ? Navigator.of(contextParent)
                                          : null;

                                      try {
                                        await action1();
                                        action2();

                                        if (navigator.canPop()) navigator.pop();
                                        if (navigatorParent?.canPop() ??
                                            false) {
                                          navigatorParent!.pop();
                                        }
                                      } catch (e) {
                                        NotificationExtension.showGetXNotification(
                                          message: "Erreur: $e",
                                          type: NotificationType.error,
                                        );
                                      } finally {
                                        setModalStateDialog(
                                          () => isLoading = false,
                                        );
                                      }
                                    },
                              child: isLoading
                                  ? CircularProgressIndicator(
                                      color: textPrimaryColor,
                                      strokeWidth: 2,
                                    )
                                  : Text(
                                      tr('confirm'),
                                      style: TextStyle(color: textPrimaryColor),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
