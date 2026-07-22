import 'package:easy_localization/easy_localization.dart';
import 'package:get/get.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kasuwa/Models/message.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/chats/chatScreen.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:url_launcher/url_launcher.dart';

void showContactDialog(
  BuildContext context,
  String adminNumber,
  AppUserData? userData,
) {
  final Uri whatsappUri = Uri.parse('https://wa.me/$adminNumber');
  // final Uri smsUri = Uri(scheme: 'sms', path: adminNumber);
  final Uri phoneUri = Uri(scheme: 'tel', path: adminNumber);

  Future<void> launchWhatsApp() async {
    if (!await launchUrl(whatsappUri, mode: LaunchMode.externalApplication)) {
      if (kDebugMode) {
        debugPrint(tr('whatsapp_error_debug'));
      }
      _showSnack(tr('whatsapp_error'));
    }
  }

  Future<void> sendSms() async {
    if (userData == null) {
      NotificationExtension.showGetXNotification(
        message: tr('needed_connect_to_chat_admin'),
        type: NotificationType.error,
      );
      return;
    }

    final adminData = await AdminService().getSupAdmin();

    if (adminData == null) {
      NotificationExtension.showGetXNotification(
        message: tr('admin_no_available'),
        type: NotificationType.error,
      );
      return;
    }

    Get.to(
      () => ChatDetailScreen(
        userData: userData,
        allAnnounces: [],
        allMarkets: [],
        announceId: '',
        otherUserData: AppUserDataResponse(userData: adminData, market: null),
      ),
    );
  }

  Future<void> makePhoneCall() async {
    if (!await launchUrl(phoneUri)) {
      _showSnack(tr('call_error'));
    }
  }

  final screenWidth = MediaQuery.of(context).size.width;
  final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Color(0xFF0C1E2C),
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: dialogWidth),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Titre
              Text(
                tr('contact_us'),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 20),

              _buildContactOption(
                icon: Icon(Icons.phone, size: 20, color: Colors.blue),
                color: Colors.blue,
                label: tr('call_admin'),
                onTap: () {
                  Navigator.pop(ctx);
                  makePhoneCall();
                },
              ),
              const SizedBox(height: 8),
              _buildContactOption(
                icon: FaIcon(
                  FontAwesomeIcons.whatsapp,
                  size: 20,
                  color: Colors.green,
                ),
                color: Colors.green,
                label: tr('whatsapp'),
                onTap: () {
                  Navigator.pop(ctx);
                  launchWhatsApp();
                },
              ),
              const SizedBox(height: 8),
              _buildContactOption(
                icon: Icon(
                  Icons.message_outlined,
                  size: 20,
                  color: Colors.deepPurple,
                ),
                color: Colors.deepPurple,
                label: tr('send_sms'),
                onTap: () {
                  Navigator.pop(ctx);
                  sendSms();
                },
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).disabledColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  tr('cancel'),
                  style: GoogleFonts.poppins(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _buildContactOption({
  required Widget icon,
  required Color color,
  required String label,
  required VoidCallback onTap,
}) {
  return Material(
    borderRadius: BorderRadius.circular(14),
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: icon),
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: textPrimaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: Colors.grey[500]),
          ],
        ),
      ),
    ),
  );
}

void _showSnack(String message) {
  NotificationExtension.showGetXNotification(
    message: message,
    type: NotificationType.error,
  );
}
