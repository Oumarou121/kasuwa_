import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/Auth/loginScreen.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:kasuwa/Views/mainScreen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class RegisterScreen extends StatefulWidget {
  final AppUserData? userData;
  const RegisterScreen({super.key, required this.userData});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _marketNameController = TextEditingController();
  final TextEditingController _marketDescController = TextEditingController();
  final TextEditingController _marketLocationController =
      TextEditingController();
  final TextEditingController _marketPhoneNumberController =
      TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  File? _profileImage;
  File? _marketLogo;
  File? _marketBanner;
  File? _vendorPhoto;
  File? _idCardFront;
  File? _idCardBack;
  Uint8List? _profileImageBytes;
  Uint8List? _marketLogoBytes;
  Uint8List? _marketBannerBytes;
  Uint8List? _vendorPhotoBytes;
  Uint8List? _idCardFrontBytes;
  Uint8List? _idCardBackBytes;
  bool _isVendor = true;
  bool _termsAccepted = false;
  String _selectedCategory = '';
  String _selectedCategoryText = tr('selectionnez_categorie');
  final AuthenticationService _auth = AuthenticationService();
  final NotificationService _notify = NotificationService();
  final AdminService _adminService = AdminService();
  bool _isPasswordVisible = false;

  bool _isSignup = false;

  int get _totalSteps => _isVendor ? (widget.userData != null ? 2 : 3) : 1;

  @override
  void initState() {
    super.initState();
    if (widget.userData != null) {
      _nameController.text = widget.userData!.name;
      _emailController.text = widget.userData!.email;
      _passwordController.text = '*************';
      _isVendor = true;

      _currentStep = 1;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(1);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _marketNameController.dispose();
    _marketDescController.dispose();
    _marketLocationController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (!_formKey.currentState!.validate()) return;

    if (_currentStep == 0 && (_phoneController.text.isEmpty)) {
      NotificationExtension.showGetXNotification(
        message: tr('invalid_phone_number'),
        type: NotificationType.warning,
      );
      return;
    }

    if (_currentStep == 1) {
      if (_marketPhoneNumberController.text.isEmpty) {
        NotificationExtension.showGetXNotification(
          message: tr('invalid_phone_number'),
          type: NotificationType.warning,
        );
        return;
      }

      if (_selectedCategory.isEmpty) {
        NotificationExtension.showGetXNotification(
          message: tr('select_category'),
          type: NotificationType.warning,
        );
        return;
      }
    }

    bool isLastStep = (_currentStep == _totalSteps - 1);

    if (isLastStep) {
      if (_isVendor && _currentStep == 2) {
        if (!_termsAccepted ||
            _vendorPhoto == null ||
            _idCardFront == null ||
            _idCardBack == null) {
          _showErrorSnackBar(tr('complete_verification_error'));
          return;
        }
      }
      _submitRegistration();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    }
  }

  void _showErrorSnackBar(String message) {
    NotificationExtension.showGetXNotification(
      message: message,
      type: NotificationType.error,
    );
  }

  void _previousStep() {
    if (widget.userData != null && _currentStep == 1) Get.back();

    if (_currentStep > 0 && !(widget.userData != null && _currentStep == 1)) {
      if (_currentStep == 2 && !_isVendor) {
        _pageController.jumpToPage(0);
        setState(() => _currentStep = 0);
        return;
      }

      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  Future<void> _submitRegistration() async {
    try {
      setState(() => _isSignup = true);
      List<String> tokens = await _adminService.getAdminTokens();
      final isVendor = _isVendor;

      if (widget.userData != null) {
        AppUserData userData = widget.userData!;
        final db = DatabaseService(userData.uid);
        final StorageService storage = StorageService();

        List<String> idsUrls = List.filled(3, "");

        if (_vendorPhoto != null) {
          idsUrls[0] = await storage.uploadIdsImage(
            file: kIsWeb ? _vendorPhotoBytes : _vendorPhoto,
            uid: userData.uid,
            type: "vendorPhoto",
          );
        }

        if (_idCardFront != null) {
          idsUrls[1] = await storage.uploadIdsImage(
            file: kIsWeb ? _idCardFrontBytes : _idCardFront,
            uid: userData.uid,
            type: "idCardFront",
          );
        }

        if (_idCardBack != null) {
          idsUrls[2] = await storage.uploadIdsImage(
            file: kIsWeb ? _idCardBackBytes : _idCardBack,
            uid: userData.uid,
            type: "idCardBack",
          );
        }

        // await db.updateUserSetting("role", "vendor");
        // await db.updateDataOfValue("ids", idsUrls);

        String marketId = await MarketService().createMarket(
          ownerId: userData.uid,
          marketName: capitalizeEachWord(_marketNameController.text),
          localization: _marketLocationController.text,
          description: _marketDescController.text,
          logo: kIsWeb ? _marketLogoBytes : _marketLogo,
          previewImage: kIsWeb ? _marketBannerBytes : _marketBanner,
          category: _selectedCategory,
          phoneNumber: _marketPhoneNumberController.text,
        );

        // await db.updateDataOfValue("marketId", marketId);
        await db.updateMultipleFields({
          "settings.role": "vendor",
          "ids": idsUrls,
          "marketId": marketId,
        });

        if (isVendor) {
          await _notify.sendNotification(
            type: "admin",
            tokens: tokens,
            title: "Nouveau vendeur",
            message:
                "Un nouveau vendeur vient de s'inscrire, Merci de procéder à la vérification.",
          );
        }

        FocusScope.of(context).unfocus();
        Get.offAll(
          () => VendorSignupConfirmationScreen(
            isVendor: isVendor,
            userData: widget.userData,
          ),
        );
      } else {
        final error = await _auth.registerWithEmailAndPassword(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          phoneNumber: _phoneController.text,
          marketName: _marketNameController.text,
          localization: _marketLocationController.text,
          marketPhoneNumber: _marketPhoneNumberController.text,
          role: isVendor ? "vendor" : "client",
          description: _marketDescController.text,
          category: _selectedCategory,
          ids: kIsWeb
              ? [
                  _profileImageBytes,
                  _vendorPhotoBytes,
                  _idCardFrontBytes,
                  _idCardBackBytes,
                ]
              : [_profileImage, _vendorPhoto, _idCardFront, _idCardBack],
          logo: kIsWeb ? _marketLogoBytes : _marketLogo,
          previewImage: kIsWeb ? _marketBannerBytes : _marketBanner,
        );

        if (error == null) {
          if (isVendor) {
            await _notify.sendNotification(
              type: "admin",
              tokens: tokens,
              title: "Nouveau vendeur",
              message:
                  "Un nouveau vendeur vient de s'inscrire, Merci de procéder à la vérification.",
            );
          }

          FocusScope.of(context).unfocus();
          Get.offAll(
            () => VendorSignupConfirmationScreen(
              isVendor: isVendor,
              userData: widget.userData,
            ),
          );
        } else {
          NotificationExtension.showGetXNotification(
            message: error,
            type: NotificationType.error,
          );
        }
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: e.toString(),
        type: NotificationType.error,
      );
    } finally {
      setState(() => _isSignup = false);
    }
  }

  Future<void> _captureImage(ImageSource source, {required String type}) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 600,
      imageQuality: 90,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();

      setState(() {
        switch (type) {
          case 'profile':
            _profileImage = File(pickedFile.path);
            _profileImageBytes = bytes;
            break;
          case 'vendor':
            _vendorPhoto = File(pickedFile.path);
            _vendorPhotoBytes = bytes;
            break;
          case 'id_front':
            _idCardFront = File(pickedFile.path);
            _idCardFrontBytes = bytes;
            break;
          case 'id_back':
            _idCardBack = File(pickedFile.path);
            _idCardBackBytes = bytes;
            break;
          case 'logo':
            _marketLogo = File(pickedFile.path);
            _marketLogoBytes = bytes;
            break;
          case 'banner':
            _marketBanner = File(pickedFile.path);
            _marketBannerBytes = bytes;
            break;
        }
      });
    }
  }

  Future<void> _deleteImage({required String type}) async {
    switch (type) {
      case 'profile':
        _profileImage = null;
        _profileImageBytes = null;
        break;
      case 'vendor':
        _vendorPhoto = null;
        _vendorPhotoBytes = null;
        break;
      case 'id_front':
        _idCardFront = null;
        _idCardFrontBytes = null;
        break;
      case 'id_back':
        _idCardBack = null;
        _idCardBackBytes = null;
        break;
      case 'logo':
        _marketLogo = null;
        _marketLogoBytes = null;
        break;
      case 'banner':
        _marketBanner = null;
        _marketBannerBytes = null;
        break;
    }

    setState(() {});
  }

  Widget _buildPlatformImage(File imageFile, {BoxFit fit = BoxFit.cover}) {
    if (kIsWeb) {
      return Image.network(
        imageFile.path,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return Icon(Iconsax.gallery, size: 40, color: primaryColor);
        },
      );
    } else {
      return Image.file(imageFile, fit: fit);
    }
  }

  Widget _buildImagePicker({
    required String label,
    required File? imageFile,
    required String type,
    bool isIdentity = false,
    bool isMe = false,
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
        GestureDetector(
          onTap: () => _showImageSourceOptions(type),
          child: Container(
            height: isIdentity ? 240 : 300,
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[600]!),
            ),
            child: imageFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildPlatformImage(imageFile, fit: BoxFit.cover),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isIdentity || type == "banner"
                              ? Iconsax.document
                              : Iconsax.user,
                          size: 32,
                          color: primaryColor,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('add_photo'),
                          style: GoogleFonts.poppins(
                            color: textSecondaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        if (imageFile != null && !_isSignup)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: Icon(Icons.edit, size: 16, color: primaryColor),
                  label: Text(
                    tr('edit'),
                    style: GoogleFonts.poppins(
                      color: primaryColor,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: () => _showImageSourceOptions(type),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _showImageSourceOptions(String type) {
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
            if (!kIsWeb) ...[
              _buildSourceOption(Icons.camera_alt, tr('take_photo'), () {
                Navigator.pop(ctx);
                _captureImage(ImageSource.camera, type: type);
              }),
              const SizedBox(height: 16),
            ],
            _buildSourceOption(
              Icons.photo_library,
              tr('choose_from_gallery'),
              () {
                Navigator.pop(ctx);
                _captureImage(ImageSource.gallery, type: type);
              },
            ),
            const SizedBox(height: 20),
            if (type == 'profile' &&
                (_profileImage != null || _profileImageBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            if (type == 'logo' &&
                (_marketLogo != null || _marketLogoBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            if (type == 'banner' &&
                (_marketBanner != null || _marketBannerBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            if (type == 'vendor' &&
                (_vendorPhoto != null || _vendorPhotoBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            if (type == 'id_card_front' &&
                (_idCardFront != null || _idCardFrontBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            if (type == 'id_card_back' &&
                (_idCardBack != null || _idCardBackBytes != null)) ...[
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteImage(type: type);
              }),
            ],

            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                tr('cancel'),
                style: GoogleFonts.poppins(
                  color: textSecondaryColor,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: cardBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: primaryColor),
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSignup,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSignup) {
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
            automaticallyImplyLeading: !_isSignup,
            elevation: 0,
            leading: _currentStep > 0
                ? IconButton(
                    icon: Icon(Icons.arrow_back, color: textPrimaryColor),
                    onPressed: _previousStep,
                  )
                : null,
            actions: [
              TextButton(
                onPressed: _isSignup
                    ? null
                    : () {
                        Get.to(() => const LoginScreen());
                      },
                child: Text(
                  tr('login'),
                  style: GoogleFonts.poppins(
                    color: primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildProgressIndicator(),
              const SizedBox(height: 24),
              _buildStepTitle(),
              const SizedBox(height: 16),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildAccountStep(),
                      if (_isVendor) _buildMarketStep(),
                      if (_isVendor) _buildVerificationStep(),
                    ],
                  ),
                ),
              ),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: List.generate(_totalSteps, (index) {
          bool isActive =
              index == _currentStep - (widget.userData != null ? 1 : 0);
          bool isCompleted =
              index < _currentStep - (widget.userData != null ? 1 : 0);
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < _totalSteps - 1 ? 8 : 0),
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
    String title, subtitle;
    switch (_currentStep) {
      case 0:
        title = tr('personal_info_title');
        subtitle = tr('personal_info_subtitle');
        break;
      case 1:
        if (_isVendor) {
          if (widget.userData != null) {
            title = tr('shop_info_title');
            subtitle = tr('shop_info_subtitle_existing');
          } else {
            title = tr('shop_info_title');
            subtitle = tr('shop_info_subtitle_new');
          }
        } else {
          title = tr('confirmation_title');
          subtitle = tr('confirmation_subtitle');
        }
        break;
      case 2:
        title = tr('identity_verification_title');
        subtitle = tr('identity_verification_subtitle');
        break;
      default:
        title = '';
        subtitle = '';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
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
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SizedBox(
        height: 50,
        child: _currentStep < _totalSteps - 1
            ? ElevatedButton(
                onPressed: _isSignup ? null : _nextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: _isSignup
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: textPrimaryColor,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            tr('next'),
                            style: GoogleFonts.poppins(
                              color: textPrimaryColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: textPrimaryColor,
                            size: 16,
                          ),
                        ],
                      ),
              )
            : Row(
                children: [
                  if (_currentStep > 0 && widget.userData == null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSignup ? null : _previousStep,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: primaryColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          tr('back'),
                          style: GoogleFonts.poppins(
                            color: primaryColor,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSignup ? null : _nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSignup
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: textPrimaryColor,
                              ),
                            )
                          : Text(
                              _isVendor && _currentStep == 2
                                  ? tr('finish')
                                  : tr('confirm'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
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
          languageCode: widget.userData?.userSettings.language ?? 'fr',
          validator: (phone) => validator?.call(phone?.completeNumber),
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
                  child: _profileImage != null
                      ? ClipOval(
                          child: _buildPlatformImage(
                            _profileImage!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : CircleAvatar(
                          radius: 60,
                          backgroundColor: cardBackgroundColor,
                          child: Icon(
                            Iconsax.user,
                            size: 40,
                            color: primaryColor,
                          ),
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
                  onPressed: () => _showImageSourceOptions('profile'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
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
              if (value == null || value.isEmpty) return tr('required');
              if (value.length < 8) return tr('invalid_phone_number');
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
          const SizedBox(height: 24),
          _buildAccountTypeCard(),
        ],
      ),
    );
  }

  Widget _buildMarketStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('market_logo'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: GestureDetector(
              onTap: () => _showImageSourceOptions('logo'),
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: cardBackgroundColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey[600]!, width: 2),
                ),
                child: _marketLogo != null
                    ? ClipOval(
                        child: SizedBox(
                          width: 150,
                          height: 150,
                          child: _buildPlatformImage(
                            _marketLogo!,
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.shop, size: 32, color: primaryColor),
                            const SizedBox(height: 8),
                            Text(
                              tr('add_market_logo'),
                              style: GoogleFonts.poppins(
                                color: textSecondaryColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          if (_marketLogo != null && !_isSignup)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    icon: Icon(Icons.edit, size: 16, color: primaryColor),
                    label: Text(
                      tr('edit'),
                      style: GoogleFonts.poppins(
                        color: primaryColor,
                        fontSize: 12,
                      ),
                    ),
                    onPressed: () => _showImageSourceOptions('logo'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Text(
            tr('market_banner'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          _buildImagePicker(
            imageFile: _marketBanner,
            type: 'banner',
            label: '',
          ),
          const SizedBox(height: 20),
          _buildFormField(
            controller: _marketNameController,
            label: tr('market_name'),
            key: 'market_name',
            icon: Iconsax.shop,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return tr('required');
              }

              if (value.length < 4) {
                return tr('invalid_market_name');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            tr('market_category'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          _buildCategoryField(),
          const SizedBox(height: 16),

          _buildPhoneField(
            controller: _marketPhoneNumberController,
            label: tr('market_phone_number'),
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
            controller: _marketDescController,
            label: tr('description'),
            key: 'description',
            icon: Iconsax.note,
            maxLines: 3,
            validator: (value) {
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            tr('market_localization'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showCategorySelector() async {
    await showCategorySelector(
      context: context,
      selectedCategory: _selectedCategory,
      onSelect: (category) {
        setState(() {
          _selectedCategory = category['label'];
          _selectedCategoryText = tr(category['label_key'] as String);
        });
      },
      primaryColor: primaryColor,
      textSecondaryColor: Colors.white70,
    );
  }

  Widget _buildCategoryField() {
    final selectedCat = categories.firstWhere(
      (cat) => cat['label'] == _selectedCategory,
      orElse: () => {'label': ''},
    );

    if (selectedCat['label'] == '') {
      return InkWell(
        onTap: _showCategorySelector,
        child: Container(
          decoration: BoxDecoration(
            color: cardBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: textSecondaryColor.withOpacity(0.3)),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.category, color: textSecondaryColor.withOpacity(0.7)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _selectedCategoryText,
                  style: GoogleFonts.poppins(
                    color: textSecondaryColor,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                color: textSecondaryColor.withOpacity(0.7),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: _showCategorySelector,
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xFF0C1E2C),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(selectedCat['icon'], color: selectedCat['color']),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedCategoryText,
                style: GoogleFonts.poppins(
                  color: textPrimaryColor,
                  fontSize: 16,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('verification_message'),
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Text(
            tr('your_photo'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          _buildImagePicker(
            imageFile: _vendorPhoto,
            type: 'vendor',
            label: '',
            isMe: true,
          ),
          const SizedBox(height: 20),
          Text(
            tr('id_card_front'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          _buildImagePicker(
            imageFile: _idCardFront,
            type: 'id_front',
            isIdentity: true,
            label: '',
          ),
          const SizedBox(height: 20),
          Text(
            tr('id_card_back'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          _buildImagePicker(
            imageFile: _idCardBack,
            type: 'id_back',
            isIdentity: true,
            label: '',
          ),
          const SizedBox(height: 30),
          GestureDetector(
            onTap: () {
              if (_isVendor) {
                setState(() => _termsAccepted = !_termsAccepted);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cardBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _termsAccepted ? primaryColor : Colors.grey,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      color: _termsAccepted ? primaryColor : Colors.transparent,
                    ),
                    child: _termsAccepted
                        ? Icon(Icons.check, size: 16, color: textPrimaryColor)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr('terms_conditions_text'),
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_vendorPhoto != null ||
              _idCardFront != null ||
              _idCardBack != null) ...[
            const SizedBox(height: 24),
            Text(
              tr('document_preview'),
              style: GoogleFonts.poppins(
                color: textPrimaryColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (_vendorPhoto != null)
                  _buildDocumentPreview(
                    _vendorPhoto!,
                    tr('your_photo'),
                    'vendor',
                  ),
                if (_idCardFront != null)
                  _buildDocumentPreview(
                    _idCardFront!,
                    tr('id_card_front'),
                    'id_front',
                  ),
                if (_idCardBack != null)
                  _buildDocumentPreview(
                    _idCardBack!,
                    tr('id_card_back'),
                    'id_back',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDocumentPreview(File imageFile, String label, String type) {
    return GestureDetector(
      onTap: () => _showImageSourceOptions(type),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 80,
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: primaryColor, width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _buildPlatformImage(imageFile, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 12),
          ),
        ],
      ),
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
        return tr('enter_full_name');
      case 'email':
        return tr('email_placeholder');
      case 'phone_number':
        return tr('phone_placeholder');
      case 'password':
        return tr('password_placeholder');
      case 'market_name':
        return tr('enter_shop_name');
      case 'description':
        return tr('enter_description');
      case 'location':
        return tr('location_placeholder');
      default:
        return '';
    }
  }

  Widget _buildAccountTypeCard() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isVendor = !_isVendor;

          if (!_isVendor) {
            _marketNameController.clear();
            _marketDescController.clear();
            _marketLocationController.clear();
            _marketLogo = null;
            _marketBanner = null;
            _vendorPhoto = null;
            _idCardFront = null;
            _idCardBack = null;
            _termsAccepted = false;
            _selectedCategory = 'Électronique';
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isVendor
              ? primaryColor.withOpacity(0.2)
              : cardBackgroundColor,
          border: Border.all(
            color: _isVendor ? primaryColor : Colors.grey[600]!,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isVendor ? primaryColor : cardBackgroundColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _isVendor ? Iconsax.shop : Iconsax.user,
                color: _isVendor ? textPrimaryColor : primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('vendor_account'),
                    style: GoogleFonts.poppins(
                      color: textPrimaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('vendor_account_subtitle'),
                    style: GoogleFonts.poppins(
                      color: textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _isVendor,
              onChanged: (value) {
                setState(() => _isVendor = value);

                if (!value) {
                  _marketNameController.clear();
                  _marketDescController.clear();
                  _marketLocationController.clear();
                  _marketLogo = null;
                  _marketBanner = null;
                  _vendorPhoto = null;
                  _idCardFront = null;
                  _idCardBack = null;
                  _termsAccepted = false;
                  _selectedCategory = 'Électronique';
                }
              },
              activeThumbColor: primaryColor,
              activeTrackColor: primaryColor.withOpacity(0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class VendorSignupConfirmationScreen extends StatelessWidget {
  final bool isVendor;
  final AppUserData? userData;

  const VendorSignupConfirmationScreen({
    super.key,
    this.isVendor = false,
    required this.userData,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Iconsax.tick_circle,
                  size: 80,
                  color: primaryColor,
                ).animate().scaleXY(duration: 500.ms),
                const SizedBox(height: 20),
                Text(
                  (userData != null)
                      ? tr('create_market_success')
                      : tr('signup_success'),
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 10),
                if (isVendor)
                  Text(
                    (userData != null)
                        ? tr('vendor_market_message')
                        : tr('vendor_signup_message'),
                    style: GoogleFonts.poppins(
                      color: textSecondaryColor,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 400.ms),
                if (!isVendor)
                  Text(
                    tr('buyer_signup_message'),
                    style: GoogleFonts.poppins(
                      color: textSecondaryColor,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 400.ms),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Get.offAll(() => MainScreen(initialIndex: 0));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      tr('back_to_home'),
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ).animate().fadeIn(duration: 500.ms),
                ),
                if (isVendor) ...[
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Get.offAll(() => MainScreen(initialIndex: 2));
                    },
                    child: Text(
                      (userData != null &&
                              userData?.userSettings.role == "supAdmin")
                          ? tr('go_to_dashboard')
                          : tr('go_to_shop'),
                      style: GoogleFonts.poppins(
                        color: primaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
