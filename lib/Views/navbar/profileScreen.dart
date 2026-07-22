import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Controllers/theme_provider.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Models/userSettings.dart';
import 'package:kasuwa/Views/Auth/forgotPasswordScreen.dart';
import 'package:kasuwa/Views/Auth/loginScreen.dart';
import 'package:kasuwa/Views/Auth/registerScreen.dart';
import 'package:kasuwa/Views/components/PrivacyPolicyPage.dart';
import 'package:kasuwa/Views/components/TermsOfUsePage.dart';
import 'package:kasuwa/Views/components/checkDocuments.dart';
import 'package:kasuwa/Views/components/help.dart';
import 'package:kasuwa/Views/components/utils.dart';
import 'package:kasuwa/Views/profile/editProfileScreen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  final AppUserData? userData;
  final List<Market> markets;
  final String adminNumber;
  const ProfileScreen({
    super.key,
    required this.userData,
    required this.markets,
    required this.adminNumber,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final passwordController = TextEditingController();
  final storage = const FlutterSecureStorage();

  @override
  Widget build(BuildContext context) {
    if (widget.userData != null) {
      DateTime? lastPressed;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          final now = DateTime.now();
          if (lastPressed == null ||
              now.difference(lastPressed!) > const Duration(seconds: 2)) {
            lastPressed = now;
            NotificationExtension.showGetXNotification(
              message: tr('press_again_to_exit'),
              type: NotificationType.info,
            );
          } else {
            SystemNavigator.pop();
          }
        },
        child: SafeArea(
          top: false,
          child: Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  snap: false,
                  floating: false,
                  backgroundColor: darkColor,
                  expandedHeight: 140,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF77CAF2), Color(0xFFE67E22)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    title: Text(
                      tr('my_settings'),
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildProfileHeader(widget.userData!),
                        const SizedBox(height: 24),

                        _buildSectionTitle(tr('account')),
                        _buildAccountCard(widget.userData!),
                        const SizedBox(height: 24),

                        _buildSectionTitle(tr('preferences')),
                        _buildPreferencesCard(widget.userData!),
                        const SizedBox(height: 24),

                        _buildSectionTitle(tr('security')),
                        _buildSecurityCard(widget.userData!),
                        const SizedBox(height: 24),

                        _buildSectionTitle(tr('support')),
                        _buildSupportCard(),
                        const SizedBox(height: 32),

                        Row(
                          children: [
                            Expanded(child: _buildLogoutButton()),
                            if (widget.userData!.userSettings.role != "admin" &&
                                widget.userData!.userSettings.role !=
                                    "supAdmin") ...[
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDeleteAccountButton(
                                  widget.userData!,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      return _buildLoginPrompt(message: tr('login_required'));
    }
  }

  Widget _buildLoginPrompt({String? message}) {
    return SafeArea(
      top: false,
      child: Scaffold(
        body: Stack(
          children: [
            Container(),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/splash_image.png',
                      width: 250,
                      height: 250,
                      fit: BoxFit.cover,
                    ),

                    Text(
                      tr('access_required'),
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      message ?? tr('login_prompt'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Get.to(() => const LoginScreen());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF77CAF2),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.3),
                        ),
                        child: Text(
                          tr('login_button'),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: textPrimaryColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextButton(
                      onPressed: () {
                        Get.to(() => RegisterScreen(userData: null));
                      },
                      child: RichText(
                        text: TextSpan(
                          text: tr('no_account_prompt'),
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          children: [
                            TextSpan(
                              text: tr('register_link'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(AppUserData userData) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF77CAF2), Color(0xFFE67E22)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 64,
                height: 64,
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: textPrimaryColor, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: userData.userSettings.profileUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: userData.userSettings.profileUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF77CAF2),
                            ),
                          ),
                          errorWidget: (context, url, error) => Icon(
                            Icons.broken_image,
                            color: Colors.grey[400]!,
                          ),
                          fadeInDuration: Duration(milliseconds: 300),
                        )
                      : Center(
                          child: Text(
                            userData.name.isNotEmpty
                                ? userData.name[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: textPrimaryColor,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userData.name,
                  style: GoogleFonts.poppins(
                    color: textPrimaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  userData.email,
                  style: GoogleFonts.poppins(
                    color: textSecondaryColor,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          if (userData.userSettings.role == "vendor")
            _buildVerificationStatus(userData),
        ],
      ),
    );
  }

  Widget _buildVerificationStatus(AppUserData userData) {
    final status = userData.userSettings.status;
    IconData icon;
    Color color;

    switch (status) {
      case "check":
        icon = Iconsax.verify5;
        color = Colors.green;
        break;
      case "pending":
        icon = Iconsax.clock;
        color = Colors.orange;
        break;
      case "rejected":
        icon = Iconsax.warning_2;
        color = Colors.red;
        break;
      default:
        icon = Icons.person_outline;
        color = Colors.grey;
    }

    return GestureDetector(
      onTap: () => _showStatusDialog(status, icon, color, userData),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              tr(status),
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmPassword(BuildContext context, bool isAccount) async {
    final passwordController = TextEditingController();
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    await showDialog(
      barrierDismissible: false,
      context: context,
      builder: (ctx) {
        bool obscureText = true;
        bool isSubmitting = false;
        String? errorMessage;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return PopScope(
              canPop: !isSubmitting,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && isSubmitting) {
                  NotificationExtension.showGetXNotification(
                    message: tr('please_wait_sending'),
                    type: NotificationType.warning,
                  );
                }
              },
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: dialogWidth),
                  child: AlertDialog(
                    backgroundColor: const Color(0xFF0C1E2C),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: const Color(0xFF77CAF2).withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    title: Center(
                      child: Text(
                        tr('confirm_password'),
                        style: GoogleFonts.poppins(
                          color: textPrimaryColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('enter_your_password_to_continue'),
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          if (errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                errorMessage!,
                                style: GoogleFonts.poppins(
                                  color: Colors.redAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          TextField(
                            controller: passwordController,
                            obscureText: obscureText,
                            style: GoogleFonts.poppins(color: textPrimaryColor),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFFFFFFF),
                              hintText: tr('enter_password'),
                              hintStyle: GoogleFonts.poppins(
                                color: Colors.white70,
                              ),
                              prefixIcon: Icon(
                                Icons.lock_outline,
                                color: const Color(0xFF77CAF2),
                                size: 20,
                              ),
                              suffixIcon: GestureDetector(
                                onTap: () {
                                  setStateDialog(() {
                                    obscureText = !obscureText;
                                  });
                                },
                                child: Icon(
                                  obscureText
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: obscureText
                                      ? Colors.grey
                                      : const Color(0xFF77CAF2),
                                  size: 20,
                                ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: const Color(0xFF77CAF2),
                                  width: 2,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isSubmitting)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: LinearProgressIndicator(
                                color: const Color(0xFF77CAF2),
                                backgroundColor: const Color(0xFFFFFFFF),
                                minHeight: 2,
                              ),
                            ),
                        ],
                      ),
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: textPrimaryColor.withOpacity(0.3),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  tr('cancel'),
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        setStateDialog(() {
                                          isSubmitting = true;
                                          errorMessage = null;
                                        });
                                        try {
                                          final user =
                                              FirebaseAuth.instance.currentUser;
                                          final password = passwordController
                                              .text
                                              .trim();
                                          if (user != null &&
                                              user.email != null) {
                                            AuthCredential credential =
                                                EmailAuthProvider.credential(
                                                  email: user.email!,
                                                  password: password,
                                                );

                                            await user
                                                .reauthenticateWithCredential(
                                                  credential,
                                                );
                                            final DatabaseService db =
                                                DatabaseService(
                                                  widget.userData!.uid,
                                                );
                                            if (isAccount) {
                                              await db.deleteUser(
                                                password: password,
                                              );
                                              Navigator.pop(ctx);
                                            } else {
                                              Market market = widget.markets
                                                  .firstWhere(
                                                    (m) =>
                                                        m.id ==
                                                        widget
                                                            .userData!
                                                            .marketId,
                                                  );

                                              final StorageService storage =
                                                  StorageService();
                                              await MarketService()
                                                  .deleteMarket(market);
                                              for (var url
                                                  in widget.userData!.ids) {
                                                if (url.isNotEmpty) {
                                                  await storage
                                                      .deleteImageFromUsers(
                                                        url,
                                                      );
                                                }
                                              }
                                              // await db.updateUserSetting(
                                              //   "role",
                                              //   "client",
                                              // );
                                              // await db.updateUserSetting(
                                              //   "status",
                                              //   "pending",
                                              // );
                                              // await db.updateUserSetting(
                                              //   "reason",
                                              //   "",
                                              // );
                                              // await db.updateDataOfValue(
                                              //   "marketId",
                                              //   "",
                                              // );
                                              await db.updateMultipleFields({
                                                "settings.role": "client",
                                                "settings.status": "pending",
                                                "settings.reason": "",
                                                "marketId": "",
                                              });
                                              Navigator.pop(ctx);
                                            }
                                          }
                                        } on FirebaseAuthException catch (e) {
                                          setStateDialog(() {
                                            errorMessage = tr(
                                              'incorrect_password',
                                            );
                                            isSubmitting = false;
                                          });
                                          debugPrint(
                                            "Erreur Firebase : ${e.message}",
                                          );
                                        } catch (e) {
                                          setStateDialog(() {
                                            errorMessage =
                                                "Erreur inattendue : $e";
                                            isSubmitting = false;
                                          });
                                        } finally {
                                          setStateDialog(() {
                                            errorMessage = null;
                                            isSubmitting = false;
                                          });
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF77CAF2),
                                  foregroundColor: textPrimaryColor,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 3,
                                ),
                                child: isSubmitting
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: textPrimaryColor,
                                        ),
                                      )
                                    : Text(
                                        tr('confirm'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showStatusDialog(
    String status,
    IconData icon,
    Color color,
    AppUserData userData,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Dialog(
          backgroundColor: cardBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: dialogWidth),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 40, color: color),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr(status),
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _getStatusMessage(status, userData),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: textSecondaryColor,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: status == "rejected"
                        ? MainAxisAlignment.spaceBetween
                        : MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                        ),
                        child: Text(
                          'OK',
                          style: GoogleFonts.poppins(color: textPrimaryColor),
                        ),
                      ),
                      if (status == "rejected")
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Get.to(
                              () => CheckDocumentsScreen(userData: userData),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            tr('go_check'),
                            style: GoogleFonts.poppins(color: textPrimaryColor),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getStatusMessage(String status, AppUserData userData) {
    switch (status) {
      case "check":
        return tr('status_verified');
      case "pending":
        return tr('status_pending_1');
      case "rejected":
        return userData.userSettings.reason.isNotEmpty
            ? "${tr('status_rejected_1')}\n(${userData.userSettings.reason})"
            : tr('status_rejected_1');
      default:
        return "";
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimaryColor,
        ),
      ),
    );
  }

  Widget _buildCard(Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildAccountCard(AppUserData userData) {
    return _buildCard(
      Column(
        children: [
          _CustomListTile(
            icon: Icons.person_outline,
            title: tr('edit_profile'),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF77CAF2)),
            onTap: () {
              Get.to(() => EditProfileScreen(userData: userData));
            },
          ),
          _buildDivider(),
          _CustomListTile(
            icon: Icons.lock_outline,
            title: tr('change_password'),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF77CAF2)),
            onTap: () {
              Get.to(() => ForgotPasswordScreen());
            },
          ),
          if (userData.userSettings.role != "admin" &&
              userData.userSettings.role != "supAdmin") ...[
            _buildDivider(),
            _CustomListTile(
              icon: Icons.account_circle_outlined,
              title: userData.userSettings.role == "client"
                  ? tr('become_reseller')
                  : tr('close_shop'),
              trailing: const Icon(
                Icons.chevron_right,
                color: Color(0xFF77CAF2),
              ),
              onTap: () async {
                if (userData.userSettings.role == "vendor") {
                  if (userData.marketId.isNotEmpty) {
                    await _confirmPassword(context, false);
                  } else {
                    NotificationExtension.showGetXNotification(
                      message: tr('no_market'),
                      type: NotificationType.warning,
                    );
                  }
                } else {
                  Get.to(() => RegisterScreen(userData: userData));
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(AppUserData userData) {
    final DatabaseService db = DatabaseService(userData.uid);

    return _buildCard(
      Column(
        children: [
          _CustomListTile(
            icon: Icons.dark_mode_outlined,
            title: tr('theme'),
            trailing: DropdownButton<String>(
              value: userData.userSettings.theme,
              items: ['light', 'dark', 'system'].map((theme) {
                return DropdownMenuItem<String>(
                  value: theme,
                  child: Text(tr(theme)),
                );
              }).toList(),
              onChanged: (value) async {
                if (value != null) {
                  context.read<ThemeProvider>().setTheme(value);
                  await db.updateUserSetting("theme", value);
                }
              },
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF77CAF2)),
              style: GoogleFonts.poppins(color: textPrimaryColor),
            ),
          ),
          _buildDivider(),

          _CustomListTile(
            icon: Icons.language,
            title: tr('language'),
            trailing: DropdownButton<String>(
              value: UserSettings.getLabelFromCode(
                userData.userSettings.language,
              ),
              items: UserSettings.languages.keys.map((lang) {
                return DropdownMenuItem<String>(
                  value: lang,
                  child: Text(tr(lang)),
                );
              }).toList(),
              onChanged: (selectedLabel) async {
                final selectedCode = UserSettings.languages[selectedLabel]!;
                await context.setLocale(Locale(selectedCode));
                await db.updateUserSetting("language", selectedCode);
              },
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF77CAF2)),
              style: GoogleFonts.poppins(color: textPrimaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard(AppUserData userData) {
    final DatabaseService db = DatabaseService(userData.uid);

    return _buildCard(
      Column(
        children: [
          _CustomSwitchTile(
            icon: Icons.fingerprint,
            title: tr('biometric_auth'),
            value: userData.userSettings.allowBiometric,
            onChanged: (v) async {
              await db.updateUserSetting("allowBiometric", v);
              await storage.write(key: 'allowBiometric', value: v.toString());
            },
          ),
          _buildDivider(),
          _CustomSwitchTile(
            icon: Icons.notifications_active_outlined,
            title: tr('notifications'),
            value: userData.userSettings.allowNotification,
            onChanged: (v) async =>
                await db.updateUserSetting("allowNotification", v),
          ),
          if (userData.userSettings.role == 'client') ...[
            _buildDivider(),
            _CustomSwitchTile(
              icon: Icons.verified_user_outlined,
              title: tr('over_18'),
              value: userData.userSettings.isOver18,
              onChanged: (v) async {
                if (v) {
                  final bool verified = await AgeVerificationService.verifyAge(
                    context,
                  );
                  if (verified) {
                    await db.updateUserSetting("isOver18", true);
                    if (mounted) {
                      NotificationExtension.showGetXNotification(
                        message: tr('age_verification_success'),
                        type: NotificationType.success,
                      );
                    }
                  } else {
                    if (mounted) {
                      setState(() {});
                    }
                  }
                } else {
                  await db.updateUserSetting("isOver18", false);
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return _buildCard(
      Column(
        children: [
          _CustomListTile(
            icon: Icons.help_outline,
            title: tr('help_center'),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF77CAF2)),
            onTap: () {
              showContactDialog(context, widget.adminNumber, widget.userData);
            },
          ),
          _buildDivider(),
          _CustomListTile(
            icon: Icons.description_outlined,
            title: tr('terms'),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF77CAF2)),
            onTap: () {
              Get.to(() => const TermsOfUsePage());
            },
          ),
          _buildDivider(),
          _CustomListTile(
            icon: Icons.security_outlined,
            title: tr('privacy_policy'),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF77CAF2)),
            onTap: () {
              Get.to(() => const PrivacyPolicyPage());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: primaryColor.withOpacity(0.2));
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 56,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.logout, color: Colors.red),
        label: Text(
          tr('logout'),
          style: GoogleFonts.poppins(
            color: Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: _confirmLogout,
      ),
    );
  }

  Widget _buildDeleteAccountButton(AppUserData userData) {
    return SizedBox(
      height: 56,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.delete_outline, color: Colors.red),
        label: Text(
          tr('delete_account'),
          style: GoogleFonts.poppins(
            color: Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: () async {
          await _confirmPassword(context, true);
        },
      ),
    );
  }

  void _confirmLogout() {
    showDialogConfirm(
      isAlert: true,
      context: context,
      msg: tr('confirm_logout_content'),
      action1: () async {
        final AuthenticationService auth = AuthenticationService();
        await auth.signOut();
      },
      action2: () {},
      contextParent: null,
    );
  }
}

class _CustomListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _CustomListTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF77CAF2), size: 20),
              const SizedBox(width: 16),
              Text(
                title,
                style: GoogleFonts.poppins(
                  color: textPrimaryColor,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              trailing ?? Container(),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CustomSwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF77CAF2), size: 20),
          const SizedBox(width: 16),
          Text(
            title,
            style: GoogleFonts.poppins(color: textPrimaryColor, fontSize: 15),
          ),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFF77CAF2),
            inactiveThumbColor: Colors.grey,
            inactiveTrackColor: Colors.grey[700],
          ),
        ],
      ),
    );
  }
}

class AgeVerificationService {
  static Future<BiometricAvailability> checkBiometricAvailability() async {
    final LocalAuthentication auth = LocalAuthentication();

    try {
      final bool canUseBiometric = await auth.canCheckBiometrics;
      if (!canUseBiometric) {
        return BiometricAvailability.notAvailable;
      }

      final List<BiometricType> availableBiometrics = await auth
          .getAvailableBiometrics();

      if (availableBiometrics.isEmpty) {
        return BiometricAvailability.notAvailable;
      }

      if (availableBiometrics.contains(BiometricType.strong) ||
          availableBiometrics.contains(BiometricType.face) ||
          availableBiometrics.contains(BiometricType.fingerprint)) {
        return BiometricAvailability.available;
      }

      return BiometricAvailability.notAvailable;
    } catch (e) {
      return BiometricAvailability.error;
    }
  }

  static Future<bool> verifyAge(BuildContext context) async {
    final biometricStatus = await checkBiometricAvailability();

    switch (biometricStatus) {
      case BiometricAvailability.available:
        return await _tryBiometricVerification(context);
      case BiometricAvailability.notAvailable:
        return await _showManualAgeVerification(context);
      case BiometricAvailability.error:
        return await _showManualAgeVerification(context);
    }
  }

  static Future<bool> _tryBiometricVerification(BuildContext context) async {
    try {
      final LocalAuthentication auth = LocalAuthentication();
      final bool authenticated = await auth.authenticate(
        localizedReason: tr('confirm_identity_age'),
      );

      if (authenticated) {
        return true;
      }

      return await _showBiometricFallbackDialog(context);
    } catch (e) {
      return await _showManualAgeVerification(context);
    }
  }

  static Future<bool> _showBiometricFallbackDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => BiometricFallbackDialog(),
        ) ??
        false;
  }

  static Future<bool> _showManualAgeVerification(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AgeVerificationDialog(),
        ) ??
        false;
  }
}

enum BiometricAvailability { available, notAvailable, error }

class AgeVerificationDialog extends StatefulWidget {
  const AgeVerificationDialog({super.key});

  @override
  State<AgeVerificationDialog> createState() => _AgeVerificationDialogState();
}

class _AgeVerificationDialogState extends State<AgeVerificationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Container(
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: primaryColor.withOpacity(0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.2),
                  blurRadius: 32,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildContent(),
                    const SizedBox(height: 32),
                    _buildActions(),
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
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primaryColor.withOpacity(0.3),
                darkColor.withOpacity(0.5),
              ],
            ),
            border: Border.all(color: primaryColor, width: 2),
          ),
          child: Icon(Icons.verified_user, size: 40, color: primaryColor),
        ),
        const SizedBox(height: 16),
        Text(
          tr('age_verification_title'),
          style: TextStyle(
            color: textPrimaryColor,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: primaryColor.withOpacity(0.3), width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: primaryColor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('age_verification_message'),
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            tr('age_verification_warning'),
            style: TextStyle(
              fontSize: 12,
              color: textSecondaryColor,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: textPrimaryColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 20),
                const SizedBox(width: 8),
                Text(
                  tr('confirm_18'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: textSecondaryColor.withOpacity(0.3),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              tr('cancel'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textSecondaryColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class BiometricFallbackDialog extends StatefulWidget {
  const BiometricFallbackDialog({super.key});

  @override
  State<BiometricFallbackDialog> createState() =>
      _BiometricFallbackDialogState();
}

class _BiometricFallbackDialogState extends State<BiometricFallbackDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: cardBackgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: primaryColor.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryColor.withOpacity(0.1),
                  border: Border.all(color: primaryColor, width: 2),
                ),
                child: Icon(Icons.fingerprint, color: primaryColor, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                tr('biometric_failed'),
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                tr('biometric_failed_message'),
                style: TextStyle(color: textSecondaryColor, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    tr('use_manual_verification'),
                    style: TextStyle(
                      color: textPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: textSecondaryColor.withOpacity(0.3),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    tr('cancel'),
                    style: TextStyle(
                      color: textSecondaryColor,
                      fontWeight: FontWeight.w600,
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
