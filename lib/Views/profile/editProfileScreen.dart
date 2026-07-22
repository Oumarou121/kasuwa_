import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class EditProfileScreen extends StatefulWidget {
  final AppUserData userData;

  const EditProfileScreen({super.key, required this.userData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  // For mobile
  File? _profileImage;

  // For web
  Uint8List? _profileImageBytes;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userData.name);
    _phoneController = TextEditingController(text: widget.userData.phoneNumber);
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _profileImage = File(pickedFile.path);
        _profileImageBytes = bytes;
      });
    }
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      showDialogConfirm(
        context: context,
        contextParent: null,
        msg: tr('confirm_change_profile'),
        action1: () async {
          AppUserData userData = widget.userData;

          final DatabaseService db = DatabaseService(userData.uid);

          final name = _nameController.text.trim();
          final phoneNumber = _phoneController.text.trim();

          if (name != userData.name) {
            db.updateDataOfValue("name", name);
          }

          if (phoneNumber != userData.phoneNumber) {
            db.updateDataOfValue("phoneNumber", phoneNumber);
          }

          final storage = StorageService();

          if (_profileImage != null || _profileImageBytes != null) {
            if (userData.userSettings.profileUrl != '') {
              await storage.deleteImageFromUsers(
                userData.userSettings.profileUrl,
              );
            }

            String url = await storage.uploadIdsImage(
              file: kIsWeb ? _profileImageBytes : _profileImage,
              uid: userData.uid,
              type: "profileImage",
            );

            await db.updateUserSetting("profileUrl", url);
          }
        },
        action2: () {
          Get.back();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr('change_profile'),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                SizedBox(height: size.height * 0.04),
                _ProfileHeader(
                  userData: widget.userData,
                  onPressed: _showImageSourceOptions,
                  profileImage: _profileImage,
                  profileImageBytes: _profileImageBytes,
                ),
                SizedBox(height: size.height * 0.06),
                _buildFormField(
                  controller: _nameController,
                  label: tr('full_name'),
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
                SizedBox(height: size.height * 0.03),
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
                SizedBox(height: size.height * 0.05),
                _buildSaveButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneField({
    required TextEditingController controller,
    required String label,
    required String key,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    final phone = PhoneNumber.parse(widget.userData.phoneNumber);
    final initialCountryIso = phone.isoCode.name;
    final initialNumber = phone.nsn;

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
          initialCountryCode: initialCountryIso,
          initialValue: initialNumber,
          decoration: InputDecoration(
            hintText: _getPlaceholder(key),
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
          languageCode: widget.userData.userSettings.language,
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

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String key,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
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
            prefixIcon: prefixText == null
                ? Icon(icon, color: const Color(0xFF77CAF2))
                : null,
          ),
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          validator: validator,
        ),
      ],
    );
  }

  String _getPlaceholder(String key) {
    switch (key) {
      case 'full_name':
        return tr('enter_full_name');
      case 'phone_number':
        return tr('phone_placeholder');
      default:
        return '';
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('choose_source'),
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textPrimaryColor,
              ),
            ),
            const SizedBox(height: 20),
            // Only show camera on mobile
            if (!kIsWeb) ...[
              _buildSourceOption(Icons.camera_alt, tr('take_photo'), () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              }),
              const SizedBox(height: 16),
            ],
            _buildSourceOption(
              Icons.photo_library,
              tr('choose_from_gallery'),
              () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (widget.userData.userSettings.profileUrl.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage();
              }),
            ],
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                tr('cancel'),
                style: GoogleFonts.poppins(color: Colors.white54, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteImage() async {
    AppUserData userData = widget.userData;
    final storage = StorageService();
    final db = DatabaseService(userData.uid);

    if (userData.userSettings.profileUrl.isEmpty) {
      return;
    }

    showDialogConfirm(
      context: context,
      contextParent: null,
      msg: tr('confirm_delete_image'),
      action1: () async {
        try {
          await storage.deleteImageFromUsers(userData.userSettings.profileUrl);

          await db.updateUserSetting("profileUrl", '');

          Get.back();
        } catch (e) {}
      },
      action2: () {
        Get.back();
      },
    );
  }

  Widget _buildSourceOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1E2C),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: const Color(0xFF77CAF2)),
            const SizedBox(width: 16),
            Text(
              label,
              style: GoogleFonts.poppins(color: textPrimaryColor, fontSize: 16),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 200.ms).scaleXY(),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _submitForm,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Color(0xFF77CAF2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: Text(
          tr('save_changes'),
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final AppUserData userData;
  final VoidCallback onPressed;
  final File? profileImage;
  final Uint8List? profileImageBytes;

  const _ProfileHeader({
    required this.userData,
    required this.onPressed,
    required this.profileImage,
    this.profileImageBytes,
  });

  Widget _buildProfileImage() {
    // Show new image if available
    if (kIsWeb && profileImageBytes != null) {
      return Image.memory(profileImageBytes!, fit: BoxFit.cover);
    } else if (!kIsWeb && profileImage != null) {
      return Image.file(profileImage!, fit: BoxFit.cover);
    }

    // Show existing profile URL
    if (userData.userSettings.profileUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: userData.userSettings.profileUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) =>
            Center(child: CircularProgressIndicator(color: Color(0xFF77CAF2))),
        errorWidget: (context, url, error) =>
            Icon(Icons.broken_image, color: Colors.grey[400]!),
        fadeInDuration: Duration(milliseconds: 300),
      );
    }

    // Show initial letter
    return Center(
      child: Text(
        userData.name.isNotEmpty ? userData.name[0] : '?',
        style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF77CAF2), Color.fromARGB(255, 214, 102, 16)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: textPrimaryColor, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipOval(child: _buildProfileImage()),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: FloatingActionButton.small(
            heroTag: "editProfile",
            onPressed: onPressed,
            backgroundColor: Color(0xFF77CAF2),
            child: Icon(Icons.edit, color: textPrimaryColor, size: 20),
          ),
        ),
      ],
    );
  }
}
