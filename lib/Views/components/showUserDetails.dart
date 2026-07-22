import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Models/userSettings.dart';
import 'package:kasuwa/Views/components/editUserScreen.dart';
import 'package:kasuwa/Views/components/utils.dart';
import 'package:kasuwa/Views/navbar/adminMarketScreen.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/Views/navbar/dashboardScreen.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:url_launcher/url_launcher.dart';

class UserDetailsScreen extends StatefulWidget {
  final AppUserData user;
  final Market? market;
  final List<Announce> allAnnounces;
  final List<Announce> announces;
  final Market? market2;
  final List<Announce> announces2;

  const UserDetailsScreen({
    super.key,
    required this.user,
    required this.market,
    required this.allAnnounces,
    required this.announces,
    required this.market2,
    required this.announces2,
  });

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final AdminService adminService = AdminService();
  Market? market;
  List<Announce> announces = [];
  Market? market2;
  List<Announce> announces2 = [];
  AppUserData? user;
  String formatPhoneNumber = "";

  @override
  void initState() {
    super.initState();
    formatterPhoneNumber(widget.user.phoneNumber);
    setState(() {
      user = widget.user;
      market = widget.market;
      announces = widget.announces;
      market2 = widget.market2;
      announces2 = widget.announces2;
    });
    debugPrint('initState');
  }

  Future<void> formatterPhoneNumber(String rawNumber) async {
    try {
      PhoneNumber phone = PhoneNumber.parse(rawNumber);
      formatPhoneNumber = phone.formatNsn();
    } catch (e) {
      formatPhoneNumber = rawNumber;
    } finally {
      setState(() {});
    }
  }

  @override
  void dispose() {
    debugPrint('dispose');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cardBackgroundColor,
      appBar: AppBar(
        title: Text(
          tr('user_details'),
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: cardBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textPrimaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit, color: primaryColor),
            onPressed: () async {
              final result = await Get.to(
                () => EditUserScreen(user: user!, market: market),
              );

              if (result != null) {
                Navigator.pop(context);
                // setState(() {
                //   user = result[0] as AppUserData;
                //   market = result[1] as Market;
                // });

                // debugPrint("=== COMPLETE MARKET DATA ===");
                // debugPrint("User marketId: '${user!.marketId}'");
                // debugPrint("User previewMarketId: '${user!.previewMarketId}'");
                // debugPrint(
                //   "Market object: ${market != null ? 'EXISTS' : 'NULL'}",
                // );
                // debugPrint("Market id: '${market?.id}'");
                // debugPrint("Market name: '${market?.name}'");
                // debugPrint("Market name is empty: ${market?.name.isEmpty}");
                // debugPrint(
                //   "Should display: ${market != null && market!.name.isNotEmpty ? market!.name : 'NOT_ASSIGNED'}",
                // );
                // debugPrint("=====================");
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderSection(context),
            _buildQuickActionsSection(context),
            _buildPersonalInfoSection(context),
            _buildPreferencesSection(),
            if (user!.userSettings.role == "vendor") ...[
              _buildStatusSection(),
              _buildMarketStatusSection(),
            ],
            // _buildActionButtons(context),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor.withOpacity(0.15),
            primaryColor.withOpacity(0.05),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Column(
        children: [
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: primaryColor, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 0,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: user!.userSettings.profileUrl.isNotEmpty
                        ? Image.network(
                            user!.userSettings.profileUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildAvatarFallback();
                            },
                          )
                        : _buildAvatarFallback(),
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _getRoleColor(user!.userSettings.role),
                    shape: BoxShape.circle,
                    border: Border.all(color: cardBackgroundColor, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: _getRoleColor(
                          user!.userSettings.role,
                        ).withOpacity(0.4),
                        blurRadius: 8,
                        spreadRadius: 0,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    _getRoleIcon(user!.userSettings.role),
                    color: textPrimaryColor,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            user!.name,
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            user!.email,
            style: TextStyle(
              color: textSecondaryColor,
              fontSize: 16,
              letterSpacing: 0.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _getRoleColor(user!.userSettings.role),
                  _getRoleColor(user!.userSettings.role).withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: _getRoleColor(
                    user!.userSettings.role,
                  ).withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getRoleIcon(user!.userSettings.role),
                  color: textPrimaryColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  tr(user!.userSettings.role).toUpperCase(),
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarFallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor.withOpacity(0.3),
            primaryColor.withOpacity(0.1),
          ],
        ),
      ),
      child: Center(
        child: Text(
          user!.name.isNotEmpty ? user!.name[0].toUpperCase() : 'U',
          style: TextStyle(
            color: primaryColor,
            fontSize: 48,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          if (user!.userSettings.role == "vendor") ...[
            Expanded(
              child: _QuickActionCard(
                icon: Icon(Icons.preview, color: Colors.green, size: 24),
                label: tr('document_preview'),
                color: Colors.teal,
                onTap: () => _showUserDocuments(user!),
              ),
            ),
            const SizedBox(width: 12),
          ] else if (user!.phoneNumber.isNotEmpty) ...[
            Expanded(
              child: _QuickActionCard(
                icon: Icon(Icons.phone, color: Colors.green, size: 24),
                label: tr('call'),
                color: Colors.green,
                onTap: () => _makePhoneCall(user!.phoneNumber),
              ),
            ),
            const SizedBox(width: 12),
          ],

          if (user!.previewMarketId != '') ...[
            Expanded(
              child: _QuickActionCard(
                icon: Icon(Icons.more_horiz, color: Colors.blue, size: 24),
                label: tr('more_action'),
                color: Colors.blue,
                onTap: () {
                  showEditDialog();
                },
              ),
            ),
          ] else if (user!.userSettings.role == "vendor" &&
              user!.userSettings.status != "check") ...[
            Expanded(
              child: _QuickActionCard(
                icon: Icon(Icons.check_circle, color: Colors.blue, size: 24),
                label: tr('approve'),
                color: Colors.blue,
                onTap: () {
                  showDialogConfirm(
                    isAlert: false,
                    context: context,
                    msg: tr('confirm_valid_user'),
                    action1: () async {
                      await adminService.approveUser(user!);
                    },
                    action2: () {
                      Navigator.pop(context);
                    },
                    contextParent: null,
                  );
                },
              ),
            ),
          ] else ...[
            Expanded(
              child: _QuickActionCard(
                icon: Icon(Icons.email, color: Colors.blue, size: 24),
                label: tr('email'),
                color: Colors.blue,
                onTap: () => _sendEmail(user!.email),
              ),
            ),
          ],

          const SizedBox(width: 12),
          Expanded(
            child: _QuickActionCard(
              icon: const FaIcon(
                FontAwesomeIcons.whatsapp,
                size: 24,
                color: Colors.green,
              ),
              label: tr('message'),
              color: Colors.green,
              onTap: () => _launchWhatsApp(user!.phoneNumber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection(BuildContext context) {
    return _SectionWrapper(
      title: tr('personal_information'),
      icon: Icons.person_outline,
      textSecondaryColor: textSecondaryColor,
      child: Column(
        children: [
          _EnhancedDetailItem(
            icon: Icons.phone_outlined,
            label: tr('phone'),
            value: user!.phoneNumber.isNotEmpty
                ? formatPhoneNumber
                : tr('not_provided'),
            textPrimaryColor: textPrimaryColor,
            textSecondaryColor: textSecondaryColor,
          ),
          if (user!.userSettings.role == "vendor")
            _EnhancedDetailItem(
              icon: Icons.store_outlined,
              label: tr('market_name'),
              value:
                  market != null &&
                      market!
                          .name
                          .isNotEmpty // ← CHANGEZ ICI
                  ? market!.name
                  : tr('not_assigned'),
              textPrimaryColor: textPrimaryColor,
              textSecondaryColor: textSecondaryColor,
              hasAction: true,
              actionIcon: Icons.visibility,
              actionColor: Colors.orange,
              onActionTap: () async {
                final result = await Get.to(
                  () => AdminMarketScreen(
                    allAnnounces: widget.allAnnounces,
                    market: market,
                    announces: announces,
                    userData: user!,
                  ),
                );

                if (result != null) {
                  setState(() {
                    announces = result[0];
                    market = result[1];
                    user = result[2];
                  });
                }
              },
              actionTooltip: tr('view_shop'),
            ),
          _EnhancedDetailItem(
            icon: Icons.calendar_today_outlined,
            label: tr('creation_date'),
            value: DateFormat(
              'dd MMMM yyyy à HH:mm',
              'fr_FR',
            ).format(user!.createdAt),
            textPrimaryColor: textPrimaryColor,
            textSecondaryColor: textSecondaryColor,
          ),
          _EnhancedDetailItem(
            icon: Icons.schedule_outlined,
            label: tr('last_login'),
            value: DateFormat(
              'dd MMMM yyyy à HH:mm',
              'fr_FR',
            ).format(user!.userSettings.lastLogin),
            textPrimaryColor: textPrimaryColor,
            textSecondaryColor: textSecondaryColor,
            hasAction: true,
            actionIcon: Icons.block,
            actionColor: Colors.red,
            onActionTap: () => _toggleUserActions(context, action: () {}),
            actionTooltip: tr('block_account'),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
    return _SectionWrapper(
      title: tr('preferences'),
      icon: Icons.tune_outlined,
      textSecondaryColor: textSecondaryColor,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  textPrimaryColor.withOpacity(0.03),
                  textPrimaryColor.withOpacity(0.01),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: textSecondaryColor.withOpacity(0.1)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ModernSettingCard(
                        icon: Icons.notifications_outlined,
                        label: tr('notifications'),
                        value: user!.userSettings.allowNotification,
                        textPrimaryColor: textPrimaryColor,
                        activeColor: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _ModernSettingCard(
                        icon: Icons.fingerprint_outlined,
                        label: tr('biometric'),
                        value: user!.userSettings.allowBiometric,
                        textPrimaryColor: textPrimaryColor,
                        activeColor: Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PreferenceItem(
                        icon: Icons.language_outlined,
                        label: tr('language'),
                        value: UserSettings.getLabelFromCode(
                          user!.userSettings.language,
                        ),
                        textPrimaryColor: textPrimaryColor,
                        textSecondaryColor: textSecondaryColor,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _PreferenceItem(
                        icon: Icons.palette_outlined,
                        label: tr('theme'),
                        value: tr(user!.userSettings.theme),
                        textPrimaryColor: textPrimaryColor,
                        textSecondaryColor: textSecondaryColor,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSection() {
    final status = user!.userSettings.status;
    final reason = user!.userSettings.reason;

    Color mainColor;
    IconData icon;
    String label;

    switch (status) {
      case "check":
        mainColor = Colors.green;
        icon = Icons.check_circle_outline;
        label = tr("validated");
        break;
      case "rejected":
        mainColor = Colors.red;
        icon = Icons.warning_amber_outlined;
        label = tr("rejected");
        break;
      case "pending":
        mainColor = Colors.orange;
        icon = Icons.hourglass_empty;
        label = tr("pending");
        break;
      default:
        mainColor = Colors.grey;
        icon = Icons.help_outline;
        label = tr("unknown");
    }

    return _SectionWrapper(
      title: tr('account_status'),
      icon: Icons.info_outline,
      textSecondaryColor: textSecondaryColor,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [mainColor.withOpacity(0.1), mainColor.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mainColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: mainColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: mainColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('account_status_format', namedArgs: {'status': label}),
                    style: TextStyle(
                      color: mainColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (reason.isNotEmpty && status == "rejected") ...[
                    const SizedBox(height: 6),
                    Text(
                      reason,
                      style: TextStyle(
                        color: textSecondaryColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketStatusSection() {
    final status = market?.status ?? "";
    final reason = market?.statusInfos ?? "";

    Color mainColor;
    IconData icon;
    String label;

    switch (status) {
      case "valid":
        mainColor = Colors.green;
        icon = Icons.check_circle_outline;
        label = tr("validated");
        break;
      case "blocked":
        mainColor = Colors.red;
        icon = Icons.warning_amber_outlined;
        label = tr("rejected");
        break;
      case "pending":
        mainColor = Colors.orange;
        icon = Icons.hourglass_empty;
        label = tr("pending");
        break;
      default:
        mainColor = Colors.grey;
        icon = Icons.help_outline;
        label = tr("unknown");
    }

    return _SectionWrapper(
      title: tr('market_status'),
      icon: Icons.info_outline,
      textSecondaryColor: textSecondaryColor,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [mainColor.withOpacity(0.1), mainColor.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mainColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: mainColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: mainColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('market_status_format', namedArgs: {'status': label}),
                    style: TextStyle(
                      color: mainColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (reason.isNotEmpty && status == "rejected") ...[
                    const SizedBox(height: 6),
                    Text(
                      reason,
                      style: TextStyle(
                        color: textSecondaryColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  Future<void> _launchWhatsApp(String phoneNumber) async {
    final whatsappUrl = Uri.parse('https://wa.me/$phoneNumber');
    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _sendEmail(String email) async {
    final Uri emailUri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    }
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'vendor':
        return Colors.green;
      case 'client':
        return Colors.blue;
      default:
        return primaryColor;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Icons.admin_panel_settings;
      case 'vendor':
        return Icons.store;
      case 'client':
        return Icons.person;
      default:
        return Icons.person;
    }
  }

  void _toggleUserActions(
    BuildContext context, {
    required VoidCallback action,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setModalStateDialog) {
              return ConstrainedBox(
                constraints: BoxConstraints(maxWidth: dialogWidth),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF1E293B),
                        const Color(0xFF0F172A),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr("choose_action"),
                        style: TextStyle(
                          color: textPrimaryColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (user!.isActive) ...[
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  showDialogConfirm(
                                    isAlert: true,
                                    context: context,
                                    msg: tr('confirm_suspend_account'),
                                    action1: () async {
                                      await adminService.disableUser(user!);
                                    },
                                    action2: () {
                                      Navigator.pop(context);
                                      action();
                                    },
                                    contextParent: null,
                                  );
                                },
                                child: _ModernActionItem(
                                  icon: Icons.pause_circle_filled_rounded,
                                  label: tr('suspend_account'),
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                          ] else ...[
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  showDialogConfirm(
                                    isAlert: false,
                                    context: context,
                                    msg: tr('confirm_active_account'),
                                    action1: () async {
                                      await adminService.enableUser(user!);
                                    },
                                    action2: () {
                                      Navigator.pop(context);
                                      action();
                                    },
                                    contextParent: null,
                                  );
                                },
                                child: _ModernActionItem(
                                  icon: Icons.check_circle,
                                  label: tr('active_account'),
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(width: 16),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                showDialogConfirm(
                                  isAlert: true,
                                  context: context,
                                  msg: tr('confirm_delete_account_content'),
                                  action1: () async {
                                    await adminService.deleteUser(user!.uid);
                                  },
                                  action2: () {
                                    Navigator.pop(context);
                                    action();
                                  },
                                  contextParent: null,
                                );
                              },
                              child: _ModernActionItem(
                                icon: Icons.delete_forever_rounded,
                                label: tr('delete_account'),
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void showEditDialog() {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dialogWidth),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Color(0xFF0C1E2C),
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
                Text(
                  tr('choose_action'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 20),

                _buildContactOption(
                  icon: Iconsax.eye,
                  color: Colors.teal,
                  label: tr('preview'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final result = await Get.to(
                      () => AdminMarketScreen(
                        allAnnounces: widget.allAnnounces,
                        market: market2,
                        announces: announces2,
                        userData: user!,
                      ),
                    );

                    if (result != null) {
                      setState(() {
                        announces = result[0];
                        market = result[1];
                        user = result[2];
                      });
                    }
                  },
                ),
                const SizedBox(height: 8),

                _buildContactOption(
                  icon: Iconsax.attach_square,
                  color: Colors.blue,
                  label: tr('attach_this_market_to_user'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showDialogConfirm(
                      isAlert: false,
                      context: context,
                      msg: tr('confirm_attach_this_market_to_user'),
                      action1: () async {
                        DatabaseService db = DatabaseService(user!.uid);
                        // await db.updateUserSetting('role', "vendor");
                        // await db.updateDataOfValue(
                        //   'marketId',
                        //   user!.previewMarketId,
                        // );
                        // await db.updateDataOfValue('previewMarketId', "");

                        await db.updateMultipleFields({
                          "settings.role": "vendor",
                          "marketId": user!.previewMarketId,
                          "previewMarketId": "",
                        });
                      },
                      action2: () {
                        Navigator.pop(context);
                      },
                      contextParent: null,
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildContactOption(
                  icon: Iconsax.trash,
                  color: Colors.red,
                  label: tr('delete_the_market'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    showDialogConfirm(
                      isAlert: true,
                      context: context,
                      msg: tr('confirm_delete_market'),
                      action1: () async {
                        final StorageService storage = StorageService();
                        await MarketService().deleteMarket(market!);
                        for (var url in user!.ids) {
                          if (url.isNotEmpty) {
                            await storage.deleteImageFromUsers(url);
                          }
                        }
                      },
                      action2: () {
                        Navigator.pop(context);
                      },
                      contextParent: null,
                    );
                  },
                ),

                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white54,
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
    required IconData icon,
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
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              Icon(Icons.chevron_right, color: textSecondaryColor),
            ],
          ),
        ),
      ),
    );
  }

  void _showUserDocuments(AppUserData user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 60,
                        height: 6,
                        decoration: BoxDecoration(
                          color: textSecondaryColor.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      tr('verification_docs'),
                      style: GoogleFonts.poppins(
                        color: textSecondaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (user.ids.isNotEmpty)
                      _buildDocumentCard(tr('seller_photo'), user.ids[0]),
                    if (user.ids.length > 1)
                      _buildDocumentCard(tr('id_front'), user.ids[1]),
                    if (user.ids.length > 2)
                      _buildDocumentCard(tr('id_back'), user.ids[2]),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDocumentCard(String title, String imageUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            _showFullScreenImage(imageUrl, title);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: cardBackgroundColor,
                    child: Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: cardBackgroundColor,
                    child: Center(child: Icon(Icons.error, color: errorColor)),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.zoom_in,
                      color: textPrimaryColor,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _showFullScreenImage(String imageUrl, String title) {
    Get.to(() => FullScreenImageViewer(title: title, imageUrl: imageUrl));
  }
}

class _SectionWrapper extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color textSecondaryColor;
  final Widget child;

  const _SectionWrapper({
    required this.title,
    required this.icon,
    required this.textSecondaryColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: textSecondaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: textSecondaryColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final Widget icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: icon,
                //Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnhancedDetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color textPrimaryColor;
  final Color textSecondaryColor;
  final bool hasAction;
  final IconData? actionIcon;
  final Color? actionColor;
  final VoidCallback? onActionTap;
  final String? actionTooltip;

  const _EnhancedDetailItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.textPrimaryColor,
    required this.textSecondaryColor,
    this.hasAction = false,
    this.actionIcon,
    this.actionColor,
    this.onActionTap,
    this.actionTooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: textPrimaryColor.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textSecondaryColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: textSecondaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: textSecondaryColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: textSecondaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (hasAction && onActionTap != null)
            Tooltip(
              message: actionTooltip ?? '',
              child: Material(
                color: actionColor?.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: onActionTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(actionIcon, color: actionColor, size: 20),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModernSettingCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final Color textPrimaryColor;
  final Color activeColor;

  const _ModernSettingCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.textPrimaryColor,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: value
            ? LinearGradient(
                colors: [
                  activeColor.withOpacity(0.15),
                  activeColor.withOpacity(0.08),
                ],
              )
            : LinearGradient(
                colors: [
                  Colors.grey.withOpacity(0.08),
                  Colors.grey.withOpacity(0.03),
                ],
              ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value
              ? activeColor.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: value
                  ? activeColor.withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: value ? activeColor : Colors.grey,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: value ? activeColor : Colors.grey,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              value ? tr('yes') : tr('no'),
              style: TextStyle(
                color: textPrimaryColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ModernActionItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PreferenceItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color textPrimaryColor;
  final Color textSecondaryColor;
  final Color color;

  const _PreferenceItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.textPrimaryColor,
    required this.textSecondaryColor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: textSecondaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
