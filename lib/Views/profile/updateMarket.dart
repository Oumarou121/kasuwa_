import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class UpdateMarketScreen extends StatefulWidget {
  final Market market;
  final AppUserData userData;
  const UpdateMarketScreen({
    super.key,
    required this.market,
    required this.userData,
  });

  @override
  State<UpdateMarketScreen> createState() => _UpdateMarketScreenState();
}

class _UpdateMarketScreenState extends State<UpdateMarketScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _marketNameController = TextEditingController();
  final TextEditingController _marketDescController = TextEditingController();
  final TextEditingController _marketLocationController =
      TextEditingController();
  final TextEditingController _marketPhoneNumberController =
      TextEditingController();
  String? _initialLogoUrl;
  String? _initialBannerUrl;

  late String _selectedCategory;
  String _selectedCategoryText = tr('electronics');

  File? _marketLogo;
  File? _marketBanner;

  Uint8List? _marketLogoBytes;
  Uint8List? _marketBannerBytes;

  bool _isSubmitting = false;
  bool _isDeleteLogo = false;
  bool _isDeleteBanner = false;

  Widget _buildPlatformImage(
    File? imageFile,
    Uint8List? imageBytes, {
    BoxFit fit = BoxFit.cover,
  }) {
    if (kIsWeb) {
      if (imageBytes != null) {
        return Image.memory(
          imageBytes,
          width: double.infinity,
          height: double.infinity,
          fit: fit,
        );
      }
    } else {
      if (imageFile != null) {
        return Image.file(
          imageFile,
          width: double.infinity,
          height: double.infinity,
          fit: fit,
        );
      }
    }
    return const SizedBox.shrink();
  }

  @override
  void initState() {
    _marketNameController.text = widget.market.name;
    _marketDescController.text = widget.market.description;
    _marketLocationController.text = widget.market.localization;
    _marketPhoneNumberController.text = widget.market.phoneNumber;
    _selectedCategory = widget.market.category;
    final selectedCat = categories.firstWhere(
      (cat) => cat['label'] == _selectedCategory,
      orElse: () => categories[0],
    );

    _selectedCategoryText = tr(selectedCat['label_key'] as String);
    _initialLogoUrl = widget.market.logo;
    _initialBannerUrl = widget.market.previewImage;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return PopScope(
      canPop: !_isSubmitting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSubmitting) {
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
            automaticallyImplyLeading: !_isSubmitting,
            elevation: 0,
            title: Text(
              tr('market_info'),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: textPrimaryColor,
              ),
            ),
            iconTheme: IconThemeData(color: textPrimaryColor),
          ),
          body: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: size.height * 0.03),
                  _buildMarketStep(),
                  SizedBox(height: size.height * 0.01),
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmMarketInfo() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });

      try {
        final StorageService storage = StorageService();

        final logoUrl = (_marketLogo != null || _marketLogoBytes != null)
            ? await storage.uploadMarketImage(
                file: kIsWeb ? _marketLogoBytes : _marketLogo,
                marketId: widget.market.id,
                type: "logo",
              )
            : _initialLogoUrl;

        final bannerUrl = (_marketBanner != null || _marketBannerBytes != null)
            ? await storage.uploadMarketImage(
                file: kIsWeb ? _marketBannerBytes : _marketBanner,
                marketId: widget.market.id,
                type: "previewImage",
              )
            : _initialBannerUrl;

        Market market = Market(
          id: widget.market.id,
          ownerId: widget.market.ownerId,
          name: _marketNameController.text.trim(),
          description: _marketDescController.text.trim(),
          localization: _marketLocationController.text.trim(),
          logo: logoUrl!,
          previewImage: bannerUrl!,
          category: _selectedCategory,
          phoneNumber: _marketPhoneNumberController.text.trim(),
          createdAt: widget.market.createdAt,
          status: widget.market.status,
          statusInfos: widget.market.statusInfos,
          reviews: widget.market.reviews,
          views: widget.market.views,
          seeStats: widget.market.seeStats,
          seeStatsDate: widget.market.seeStatsDate,
        );

        await MarketService().updateMarket(market);
        if ((_marketLogo == null || _marketLogoBytes == null) &&
            _isDeleteLogo) {
          await storage.deleteImageFromMarkets(widget.market.logo);
        }

        if ((_marketBanner == null || _marketBannerBytes == null) &&
            _isDeleteBanner) {
          await storage.deleteImageFromMarkets(widget.market.previewImage);
        }

        Get.back(result: market);
      } catch (e) {
        debugPrint('Error updating market info: $e');

        NotificationExtension.showGetXNotification(
          message: "Erreur lors de la mise à jour",
          type: NotificationType.error,
        );
      } finally {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: _isSubmitting ? null : _confirmMarketInfo,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: _isSubmitting
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: textPrimaryColor,
                  ),
                )
              : Text(
                  tr('finish'),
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
                child: (_marketLogo != null || _marketLogoBytes != null)
                    ? ClipOval(
                        child: SizedBox(
                          width: 150,
                          height: 150,
                          child: _buildPlatformImage(
                            _marketLogo,
                            _marketLogoBytes,
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    : _initialLogoUrl != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: _initialLogoUrl!,
                          width: 150,
                          height: 150,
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
            imageBytes: _marketBannerBytes,
            type: 'banner',
            label: '',
          ),
          const SizedBox(height: 20),
          _buildFormField(
            controller: _marketNameController,
            label: tr('market_name'),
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
            key: 'market_phone_number',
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
          const SizedBox(height: 8),
          _buildLocationField(),
        ],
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
    final phone = PhoneNumber.parse(widget.market.phoneNumber);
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
      orElse: () => categories[0],
    );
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

  Widget _buildLocationField() {
    return GestureDetector(
      onTap: () {},
      child: AbsorbPointer(
        child: Container(
          decoration: BoxDecoration(
            color: cardBackgroundColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Iconsax.location, size: 20, color: primaryColor),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    style: GoogleFonts.poppins(color: textPrimaryColor),
                    decoration: InputDecoration(
                      hintText: tr('localization'),
                      hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    controller: _marketLocationController,
                    validator: (val) {
                      if (val == null || val.isEmpty) return tr('required');
                      if (val.length < 4) return tr('invalid_localization');
                      return null;
                    },
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: primaryColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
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
            hintText: _getPlaceholder(label),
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
          ),
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildImagePicker({
    required String label,
    required File? imageFile,
    required Uint8List? imageBytes,
    required String type,
    bool isIdentity = false,
  }) {
    // final hasImage =
    //     imageFile != null || imageBytes != null || _initialBannerUrl != null;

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
            height: isIdentity ? 120 : 150,
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[600]!),
            ),
            child: (imageFile != null || imageBytes != null)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildPlatformImage(
                      imageFile,
                      imageBytes,
                      fit: BoxFit.cover,
                    ),
                  )
                : _initialBannerUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: _initialBannerUrl!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF77CAF2),
                        ),
                      ),
                      errorWidget: (context, url, error) =>
                          Icon(Icons.broken_image, color: Colors.grey[400]!),
                      fadeInDuration: Duration(milliseconds: 300),
                    ),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Iconsax.document, size: 32, color: primaryColor),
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
      ],
    );
  }

  Future<void> _deleteMarketImage(String type) async {
    if (type == 'logo') {
      if (_marketLogo != null || _marketLogoBytes != null) {
        _marketLogo = null;
        _marketLogoBytes = null;
      } else if (widget.market.logo.isNotEmpty) {
        _initialLogoUrl = "";
        _isDeleteLogo = true;
      }
    } else {
      if (_marketBanner != null || _marketBannerBytes != null) {
        _marketBanner = null;
        _marketBannerBytes = null;
      } else if (widget.market.previewImage.isNotEmpty) {
        _initialBannerUrl = "";
        _isDeleteBanner = true;
      }
    }

    setState(() {});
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

            if (type == "logo" &&
                (widget.market.logo.isNotEmpty ||
                    _marketLogo != null ||
                    _marketLogoBytes != null)) ...[
              const SizedBox(height: 20),
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteMarketImage(type);
              }),
            ],

            if (type == "banner" &&
                (widget.market.previewImage.isNotEmpty ||
                    _marketBanner != null ||
                    _marketBannerBytes != null)) ...[
              const SizedBox(height: 20),
              _buildSourceOption(Icons.delete, tr('delete'), () {
                Navigator.pop(ctx);
                _deleteMarketImage(type);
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

  String _getPlaceholder(String label) {
    switch (label) {
      case 'Nom complet':
        return tr('enter_full_name');
      case 'Adresse email':
        return tr('email_placeholder');
      case 'Numéro de téléphone':
        return tr('phone_placeholder');
      case 'Mot de passe':
        return tr('password_placeholder');
      case 'Nom de la boutique':
        return tr('enter_shop_name');
      case 'Description':
        return tr('enter_description');
      case 'Localisation':
        return tr('location_placeholder');
      default:
        return '';
    }
  }
}
