import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/favorite.dart';
import 'package:kasuwa/Models/userSettings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  bool _isSubmit = false;
  bool _isPasswordVisible = false;
  String _selectedRole = 'client';
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSubmit) {
          NotificationExtension.showGetXNotification(
            message: tr('please_wait_sending'),
            type: NotificationType.warning,
          );
        }
      },
      child: SafeArea(
        top: false,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              tr('add_user'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            automaticallyImplyLeading: !_isSubmit,
          ),

          body: Column(
            children: [
              _buildProgressIndicator(),
              const SizedBox(height: 24),
              _buildStepTitle(),
              const SizedBox(height: 16),
              Expanded(
                child: Form(key: _formKey, child: _buildAccountStep()),
              ),
              const SizedBox(height: 16),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: primaryColor, width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: cardBackgroundColor,
                    child: Icon(Iconsax.user, size: 40, color: primaryColor),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: Icon(Icons.add, size: 16, color: primaryColor),
                  label: Text(
                    tr('add_photo'),
                    style: GoogleFonts.poppins(
                      color: primaryColor,
                      fontSize: 14,
                    ),
                  ),
                  onPressed: () {
                    NotificationExtension.showGetXNotification(
                      message: tr('allow_for_user_only'),
                      type: NotificationType.info,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildFormField(
            controller: _nameController,
            label: tr('enter_their_full_name'),
            key: 'full_name',
            icon: Iconsax.user,
            keyboardType: TextInputType.name,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return tr('required');
              }

              if (value.length < 4) {
                return tr('invalid_full_name');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildFormField(
            controller: _emailController,
            label: tr('email'),
            key: 'email',
            icon: Iconsax.message,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return tr('required');
              }
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(value)) {
                return tr('invalid_email');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          _buildPhoneField(
            controller: _phoneController,
            label: tr('phone_number'),
            key: 'phone_number',
            icon: Iconsax.call,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return tr('required');
              }
              if (value.length < 8) {
                return tr('invalid_phone_number');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildFormField(
            controller: _passwordController,
            label: tr('password'),
            key: 'password',
            icon: Iconsax.lock,
            isPasswordField: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return tr('required');
              }
              if (value.length < 6) {
                return tr('invalid_password');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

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
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF77CAF2)),
              style: GoogleFonts.poppins(color: textPrimaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField({
    required TextEditingController controller,
    required String label,
    required String key,
    required IconData icon,
    String initialCountryCode = 'NE',
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        IntlPhoneField(
          // controller: controller,
          countries: [
            Country(
              name: "Niger",
              flag: "🇳🇪",
              code: "NE",
              dialCode: "227",
              nameTranslations: {"en": "Niger", "fr": "Niger"},
              minLength: 8,
              maxLength: 8,
            ),
          ],
          initialCountryCode: initialCountryCode,
          decoration: InputDecoration(
            hintText: tr("phone_placeholder"),
            hintStyle: TextStyle(color: Colors.white54),
            filled: true,
            fillColor: const Color(0xFF0C1E2C),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            prefixIcon: Icon(icon, color: const Color(0xFF77CAF2)),
          ),
          style: TextStyle(color: textPrimaryColor),
          keyboardType: TextInputType.phone,
          languageCode: 'fr',
          validator: (value) {
            if (value == null || value.number.isEmpty) {
              return tr('required');
            }
            if (value.number.length < 8) {
              return tr('invalid_phone_number');
            }
            return validator?.call(value.number);
          },
          onChanged: (phone) {
            controller.text = phone.completeNumber;
          },
          onCountryChanged: (country) {
            print('Country changed: ${country.dialCode}');
          },
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: List.generate(1, (index) {
          bool isActive = index == 1;
          bool isCompleted = index < 1;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < 1 - 1 ? 8 : 0),
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: isCompleted ? primaryColor : Colors.grey[600],
                  borderRadius: BorderRadius.circular(2),
                ),
                child: isActive
                    ? AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [primaryColor, accentColor],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      )
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepTitle() {
    String title = tr('identity_verification_title');
    String subtitle = tr('their_identity_verification_subtitle');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: textPrimaryColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String key,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isPasswordField = false,
    int maxLines = 1,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          style: TextStyle(color: textPrimaryColor),
          decoration: InputDecoration(
            prefixText: prefixText,
            prefixStyle: TextStyle(color: textPrimaryColor),
            hintText: _getPlaceholder(key),
            hintStyle: TextStyle(color: textSecondaryColor),
            filled: true,
            fillColor: cardBackgroundColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            prefixIcon: prefixText == null
                ? Icon(icon, color: primaryColor)
                : null,
            suffixIcon: isPasswordField
                ? IconButton(
                    icon: Icon(
                      _isPasswordVisible ? Iconsax.eye_slash : Iconsax.eye,
                      color: primaryColor,
                    ),
                    onPressed: () => setState(
                      () => _isPasswordVisible = !_isPasswordVisible,
                    ),
                  )
                : null,
          ),
          keyboardType: keyboardType,
          obscureText: isPasswordField && !_isPasswordVisible,
          maxLines: isPasswordField ? 1 : maxLines,
          validator: validator,
        ),
      ],
    );
  }

  String _getPlaceholder(String key) {
    switch (key) {
      case 'full_name':
        return tr('enter_their_full_name');
      case 'email':
        return tr('email_placeholder');
      case 'phone_number':
        return tr('phone_placeholder');
      case 'password':
        return tr('password_placeholder');
      default:
        return '';
    }
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: _isSubmit ? null : _submitRegistration,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: _isSubmit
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
                    color: textPrimaryColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  void _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmit = true);

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    final role = _selectedRole;

    // Préparer les données utilisateur
    final userSettings = UserSettings(
      profileUrl: "",
      allowBiometric: false,
      allowNotification: false,
      isOver18: false,
      localization: 'Niamey',
      language: "fr",
      theme: "dark",
      role: role,
      status: "pending",
      reason: "",
      lastLogin: DateTime.now(),
    );

    final favorite = Favorite(announces: [], markets: []);

    try {
      final adminService = AdminService();

      bool success = await adminService.createUser(
        name: name,
        email: email,
        phoneNumber: '+227$phone',
        password: password,
        userSettings: userSettings.toMap(),
        favorite: favorite.toMap(),
      );

      if (success) {
        Get.back();

        NotificationExtension.showGetXNotification(
          message: tr('user_created_success'),
          type: NotificationType.success,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: e.toString(),
        type: NotificationType.error,
      );
    } finally {
      setState(() => _isSubmit = false);
    }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('user_role'),
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          borderRadius: BorderRadius.circular(14),
          color: Color(0xFF0C1E2C),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
        ),
      ],
    );
  }
}
