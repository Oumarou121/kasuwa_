import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Views/Auth/loginScreen.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final AuthenticationService _auth = AuthenticationService();
  bool _isSending = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String _email = "";

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSending,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSending) {
          NotificationExtension.showGetXNotification(
            message: tr('please_wait_sending'),
            type: NotificationType.warning,
          );
        }
      },
      child: SafeArea(
        top: false,
        child: Scaffold(
          appBar: AppBar(automaticallyImplyLeading: !_isSending),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 40),
                  _buildDescriptionText(),
                  const SizedBox(height: 30),
                  _buildEmailField(),
                  const SizedBox(height: 30),
                  _buildSendButton(),
                  const SizedBox(height: 20),
                  _buildBackToLoginLink(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('forgot_password'),
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: textPrimaryColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('reset_password_instructions'),
          style: GoogleFonts.poppins(fontSize: 14, color: textSecondaryColor),
        ),
      ],
    );
  }

  Widget _buildDescriptionText() {
    return Text(
      tr('forgot_password_description'),
      style: GoogleFonts.poppins(fontSize: 14, color: textSecondaryColor),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('email'),
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          onChanged: (val) => _email = val,
          validator: (val) {
            if (val == null || val.isEmpty) return tr('required');
            if (!isValidEmail(val)) return tr('invalid_email');
            return null;
          },
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.poppins(color: textPrimaryColor),
          decoration: InputDecoration(
            hintText: 'exemple@email.com',
            hintStyle: GoogleFonts.poppins(color: Colors.white),
            prefixIcon: Icon(Iconsax.direct, color: cardBackgroundColor),
            filled: true,
            fillColor: primaryColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isSending
            ? null
            : () {
                if (_formKey.currentState!.validate()) resetPassword();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: cardBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isSending
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                tr('send'),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildBackToLoginLink() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            tr('remember_password'),
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: _isSending
                ? null
                : () => Get.to(() => const LoginScreen()),

            child: Text(
              tr('login'),
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: cardBackgroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool isValidEmail(String value) {
    final RegExp emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(value);
  }

  void resetPassword() async {
    setState(() => _isSending = true);

    try {
      final error = await _auth.resetPassword(email: _email);

      debugPrint(error);
      if (error == null) {
        Future.delayed(Duration(milliseconds: 100), () {
          NotificationExtension.showGetXNotification(
            message: tr('success_forgot_password'),
            type: NotificationType.success,
          );
        });
        Get.back();
      } else {
        NotificationExtension.showGetXNotification(
          message: error,
          type: NotificationType.error,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: tr('error_occurred'),
        type: NotificationType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }
}
