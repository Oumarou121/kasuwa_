import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';

class EditUserScreen extends StatefulWidget {
  final AppUserData user;
  final Market? market;

  const EditUserScreen({super.key, required this.user, required this.market});

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  // late TextEditingController _nameController;
  // late TextEditingController _emailController;
  // late TextEditingController _phoneController;
  // late TextEditingController _marketIdController;
  late String _selectedRole;
  late String _selectedStatus;
  // late String _selectedLanguage;
  // late String _selectedTheme;
  // late bool _allowNotifications;
  // late bool _allowBiometric;
  String? _selectedReason = 'Informations incomplètes';
  String customReason = '';
  bool _showCustomInput = false;
  String status = 'pending';
  final TextEditingController _customReasonController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  AppUserData? user;
  AppUserData? updatedUser;
  Market? updatedMarket;

  // String? _newProfileImagePath;

  @override
  void initState() {
    super.initState();
    setState(() {
      user = widget.user;
      status = widget.user.userSettings.status;
    });
    _initializeControllers();
  }

  void _initializeControllers() {
    // _nameController = TextEditingController(text: user!.name);
    // _emailController = TextEditingController(text: user!.email);
    // _phoneController = TextEditingController(text: user!.phoneNumber);
    // _marketIdController = TextEditingController(text: user!.marketId);
    _selectedRole = user!.userSettings.role;
    _selectedStatus = user!.userSettings.status;
    // _selectedLanguage = user!.userSettings.language;
    // _selectedTheme = user!.userSettings.theme;
    // _allowNotifications = user!.userSettings.allowNotification;
    // _allowBiometric = user!.userSettings.allowBiometric;
  }

  @override
  void dispose() {
    // _nameController.dispose();
    // _emailController.dispose();
    // _phoneController.dispose();
    // _marketIdController.dispose();
    _customReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isLoading) {
          NotificationExtension.showGetXNotification(
            message: tr('please_wait_sending'),
            type: NotificationType.warning,
          );
        }
      },
      child: SafeArea(
        top: false,
        child: Scaffold(
          backgroundColor: darkColor,
          appBar: _buildAppBar(),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileHeader(user!),
                  const SizedBox(height: 20),
                  _buildRoleAndStatusSection(),
                  const SizedBox(height: 20),
                  _buildActionButtons(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: darkColor,
      elevation: 0,
      automaticallyImplyLeading: !_isLoading,
      title: Text(
        tr('edit_user'),
        style: TextStyle(
          color: textPrimaryColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildProfileHeader(AppUserData userData) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1E2C),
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
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          if (userData.userSettings.role == "vendor")
            _buildVerificationStatus(),
        ],
      ),
    );
  }

  Widget _buildVerificationStatus() {
    // final status = userData.userSettings.status;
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

    return Container(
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
    );
  }

  Widget _buildRoleAndStatusSection() {
    final List<String> predefinedReasons = [
      'Informations incomplètes',
      'Documents non valides',
      'Non-respect des conditions',
      'Profil suspect',
      'Autre raison',
    ];

    return _SectionCard(
      title: tr('role_and_status'),
      icon: Icons.admin_panel_settings,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Color(0xFF0C1E2C),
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
            child: Column(
              children: [
                _CustomListTile(
                  icon: Icons.work,
                  title: tr('role'),
                  trailing: DropdownButton<String>(
                    value: _selectedRole,
                    items: ['admin', 'vendor', 'client'].map((role) {
                      return DropdownMenuItem<String>(
                        value: role,
                        child: Text(tr(role)),
                      );
                    }).toList(),
                    onChanged: (value) async {
                      if (value != null) {
                        setState(() => _selectedRole = value);
                      }
                    },
                    underline: const SizedBox(),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: Color(0xFF77CAF2),
                    ),
                    style: GoogleFonts.poppins(color: textPrimaryColor),
                  ),
                ),
                if (_selectedRole == "vendor") ...[
                  Divider(height: 1, color: primaryColor.withOpacity(0.2)),
                  _CustomListTile(
                    icon: Icons.info,
                    title: tr('status'),
                    trailing: DropdownButton<String>(
                      value: _selectedStatus,
                      items: ['pending', 'rejected', 'check'].map((status) {
                        return DropdownMenuItem<String>(
                          value: status,
                          child: Text(tr(status)),
                        );
                      }).toList(),
                      onChanged: (selectedLabel) async {
                        setState(() => _selectedStatus = selectedLabel!);
                      },
                      underline: const SizedBox(),
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Color(0xFF77CAF2),
                      ),
                      style: GoogleFonts.poppins(color: textPrimaryColor),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_selectedStatus == "rejected") ...[
            const SizedBox(height: 20),
            Text(
              tr('select_reason'),
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF0C1E2C),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primaryColor.withOpacity(0.3)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  dropdownColor: const Color(0xFF0C1E2C),
                  value: _selectedReason,
                  icon: Icon(Icons.arrow_drop_down, color: primaryColor),
                  items: predefinedReasons.map((String reason) {
                    return DropdownMenuItem<String>(
                      value: reason,
                      child: Text(
                        reason,
                        style: TextStyle(color: textPrimaryColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedReason = newValue;
                      _showCustomInput = newValue == 'Autre raison';
                      if (!_showCustomInput) {
                        _customReasonController.clear();
                      }
                    });
                  },
                ),
              ),
            ),

            if (_showCustomInput) ...[
              const SizedBox(height: 20),
              Text(
                tr('custom_reason'),
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _customReasonController,
                maxLines: 3,
                style: TextStyle(color: textPrimaryColor),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: darkColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  hintText: tr('rejection_reason'),
                  hintStyle: const TextStyle(color: Colors.white54),
                ),
                validator: (value) {
                  if (_showCustomInput && (value == null || value.isEmpty)) {
                    return tr('custom_reason');
                  }
                  return null;
                },
                onChanged: (value) => customReason = value,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _saveChanges,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: textPrimaryColor,
                  ),
                )
              : Text(
                  tr('save'),
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      String rejectionReason = _showCustomInput
          ? _customReasonController.text.trim()
          : (_selectedReason ?? '');

      DatabaseService db = DatabaseService(user!.uid);
      AdminService as = AdminService();
      String marketStatus = '';
      String marketStatusInfos = '';

      if (_selectedRole != user!.userSettings.role) {
        await db.updateUserSetting('role', _selectedRole);

        switch (user!.userSettings.role) {
          case 'vendor':
            if (_selectedRole != 'vendor') {
              await db.updateMultipleFields({
                'previewMarketId': user!.marketId,
                'marketId': "",
              });
            }
            break;
          default:
            if (_selectedRole == 'vendor' && user!.previewMarketId.isNotEmpty) {
              await db.updateMultipleFields({
                'marketId': user!.previewMarketId,
                'previewMarketId': "",
              });
            }
        }
      }

      if (_selectedStatus != user!.userSettings.status) {
        if (_selectedStatus == "check") {
          await as.approveUser(user!);
          marketStatus = 'valid';
          marketStatusInfos = '';
        } else if (_selectedStatus == "rejected") {
          await as.rejectUser(user!, rejectionReason);
          marketStatus = 'blocked';
          marketStatusInfos = rejectionReason;
        } else if (_selectedStatus == "pending") {
          await as.pendingUser(user!);
          marketStatus = 'pending';
          marketStatusInfos = '';
        }
      }

      final userSettings = user!.userSettings.copyWith(
        role: _selectedRole,
        status: _selectedStatus,
        reason: _selectedStatus == "rejected" ? rejectionReason : '',
      );
      status = _selectedStatus;

      updatedUser = user!.copyWith(
        marketId: _selectedRole == 'vendor'
            ? user?.previewMarketId ?? user!.marketId
            : user!.marketId,
        previewMarketId:
            (user?.userSettings.role == 'vendor' && _selectedRole != 'vendor')
            ? user!.marketId
            : user!.previewMarketId,
        userSettings: userSettings,
      );

      updatedMarket = widget.market!.copyWith(
        status: marketStatus,
        statusInfos: marketStatusInfos,
      );

      if (mounted) setState(() => _isLoading = false);
      Navigator.of(context).pop([updatedUser, updatedMarket]);
      NotificationExtension.showGetXNotification(
        message: tr('user_updated_successfully'),
        type: NotificationType.success,
      );
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: tr('error_updating_user'),
        type: NotificationType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: primaryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _CustomListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;

  const _CustomListTile({
    required this.icon,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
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
