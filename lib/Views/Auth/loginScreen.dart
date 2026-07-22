import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Views/Auth/forgotPasswordScreen.dart';
import 'package:kasuwa/Views/Auth/registerScreen.dart';
import 'package:kasuwa/Views/mainScreen.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthenticationService _auth = AuthenticationService();
  bool _isPasswordVisible = false;
  bool _isSignin = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final storage = const FlutterSecureStorage();
  final LocalAuthentication auth = LocalAuthentication();
  String? savedEmail;
  String? savedPassword;
  String? savedAllowBiometric;
  late final TextEditingController _emailController = TextEditingController();
  bool _isAllowBiometric = false;
  String _email = "";
  String _password = "";

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void loadData() async {
    savedEmail = await storage.read(key: 'email');
    savedPassword = await storage.read(key: 'password');
    savedAllowBiometric = await storage.read(key: 'allowBiometric') ?? "false";

    if (savedEmail != null) {
      setState(() {
        _isAllowBiometric = (savedAllowBiometric?.toLowerCase() == 'true');
        _emailController.text = savedEmail!;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSignin,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSignin) {
          NotificationExtension.showGetXNotification(
            message: tr('please_wait_sending'),
            type: NotificationType.warning,
          );
        }
      },
      child: SafeArea(
        top: false,
        child: Scaffold(
          appBar: AppBar(automaticallyImplyLeading: !_isSignin),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 40),
                    _buildEmailField(),
                    const SizedBox(height: 20),
                    _buildPasswordField(),
                    const SizedBox(height: 10),
                    _buildForgotPasswordLink(),
                    const SizedBox(height: 30),
                    _buildLoginButton(),
                    if (_isAllowBiometric) ...[
                      const SizedBox(height: 15),
                      _buildLoginBiometricButton(),
                    ],
                    const SizedBox(height: 10),
                    _buildRegisterLink(),
                    const SizedBox(height: 20),
                  ],
                ),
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
          tr('welcome_back'),
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: textPrimaryColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('login_to_continue'),
          style: GoogleFonts.poppins(fontSize: 14, color: textSecondaryColor),
        ),
      ],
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
          controller: _emailController,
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

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('password'),
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          onChanged: (val) => _password = val,
          validator: (val) {
            if (val == null || val.isEmpty) return tr('required');
            if (val.length < 6) return tr('invalid_password');
            return null;
          },
          obscureText: !_isPasswordVisible,
          style: GoogleFonts.poppins(color: textSecondaryColor),
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: GoogleFonts.poppins(color: Colors.white),
            prefixIcon: Icon(Iconsax.lock, color: cardBackgroundColor),
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Iconsax.eye_slash : Iconsax.eye,
                color: cardBackgroundColor,
              ),
              onPressed: () =>
                  setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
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

  Widget _buildForgotPasswordLink() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: _isSignin
            ? null
            : () => Get.to(() => const ForgotPasswordScreen()),

        child: Text(
          tr('forgot_password'),
          style: GoogleFonts.poppins(
            color: cardBackgroundColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isSignin
            ? null
            : () {
                if (_formKey.currentState!.validate()) signIn();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: cardBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isSignin
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                tr('login'),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginBiometricButton() {
    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primaryColor, width: 2),
        ),
        child: IconButton(
          onPressed: _signInWithBiometrics,
          icon: Icon(
            Icons.face,
            size: 30,
            color: primaryColor.withOpacity(0.8),
          ),
        ),
      ),
    );
  }

  Future<void> _signInWithBiometrics() async {
    try {
      setState(() => _isSignin = true);

      bool isAuthenticated = await auth.authenticate(
        localizedReason: tr('reason'),
        authMessages: [
          AndroidAuthMessages(
            signInTitle: tr('signInTitle'),
            cancelButton: tr('cancelButton'),
            signInHint: tr('hint'),
          ),
          IOSAuthMessages(cancelButton: tr('cancelButton')),
        ],
      );

      if (isAuthenticated) {
        if (savedEmail != null && savedPassword != null) {
          String? error = await _auth.signInWithEmailAndPassword(
            email: savedEmail!,
            password: savedPassword!,
          );

          if (error == null) {
            FocusScope.of(context).unfocus();
            Get.offAll(() => MainScreen(initialIndex: 0));
          } else {
            NotificationExtension.showGetXNotification(
              message: error,
              type: NotificationType.error,
            );
          }
        } else {
          NotificationExtension.showGetXNotification(
            message: tr('please_login_first'),
            type: NotificationType.warning,
          );
        }
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: tr('biometric_unavailable'),
        type: NotificationType.warning,
      );
    } finally {
      setState(() => _isSignin = false);
    }
  }

  Widget _buildRegisterLink() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            tr('not_have_account'),
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: _isSignin
                ? null
                : () {
                    Get.to(() => RegisterScreen(userData: null));
                  },
            child: Text(
              tr('register'),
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

  void signIn() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSignin = true);
      final email = _email != "" ? _email : savedEmail;

      try {
        String? error = await _auth.signInWithEmailAndPassword(
          email: email!,
          password: _password,
        );

        if (error == null) {
          FocusScope.of(context).unfocus();
          Get.offAll(() => MainScreen(initialIndex: 0));
        } else {
          NotificationExtension.showGetXNotification(
            message: error,
            type: NotificationType.error,
          );
        }
      } catch (e) {
        NotificationExtension.showGetXNotification(
          message: e.toString(),
          type: NotificationType.error,
        );
      } finally {
        if (mounted) {
          setState(() => _isSignin = false);
        }
      }
    }
  }
}
