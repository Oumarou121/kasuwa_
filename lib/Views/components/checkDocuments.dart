import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class CheckDocumentsScreen extends StatefulWidget {
  final AppUserData userData;
  const CheckDocumentsScreen({super.key, required this.userData});

  @override
  State<CheckDocumentsScreen> createState() => _CheckDocumentsScreenState();
}

class _CheckDocumentsScreenState extends State<CheckDocumentsScreen> {
  File? _vendorPhoto;
  File? _idCardFront;
  File? _idCardBack;

  Uint8List? _vendorPhotoBytes;
  Uint8List? _idCardFrontBytes;
  Uint8List? _idCardBackBytes;

  bool _isSubmit = false;
  bool _termsAccepted = false;

  Widget _buildPlatformImage(
    File? imageFile,
    Uint8List? imageBytes, {
    BoxFit fit = BoxFit.cover,
  }) {
    if (kIsWeb) {
      if (imageBytes != null) {
        return Image.memory(imageBytes, fit: fit);
      }
    } else {
      if (imageFile != null) {
        return Image.file(imageFile, fit: fit);
      }
    }
    return const SizedBox.shrink();
  }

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
          appBar: AppBar(automaticallyImplyLeading: !_isSubmit),
          body: Column(
            children: [
              _buildProgressIndicator(),
              const SizedBox(height: 24),
              _buildStepTitle(),
              const SizedBox(height: 16),
              Expanded(child: _buildVerificationStep()),
            ],
          ),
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
            imageBytes: _vendorPhotoBytes,
            type: 'vendor',
            label: '',
            isMe: true,
            imageUrl: widget.userData.ids[0],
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
            imageBytes: _idCardFrontBytes,
            type: 'id_front',
            isIdentity: true,
            label: '',
            imageUrl: widget.userData.ids[1],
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
            imageBytes: _idCardBackBytes,
            type: 'id_back',
            isIdentity: true,
            label: '',
            imageUrl: widget.userData.ids[2],
          ),
          const SizedBox(height: 30),
          GestureDetector(
            onTap: () {
              setState(() => _termsAccepted = !_termsAccepted);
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
              _idCardBack != null ||
              _vendorPhotoBytes != null ||
              _idCardFrontBytes != null ||
              _idCardBackBytes != null) ...[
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
                if (_vendorPhoto != null || _vendorPhotoBytes != null)
                  _buildDocumentPreview(
                    _vendorPhoto,
                    _vendorPhotoBytes,
                    tr('your_photo'),
                    'vendor',
                  ),
                if (_idCardFront != null || _idCardFrontBytes != null)
                  _buildDocumentPreview(
                    _idCardFront,
                    _idCardFrontBytes,
                    tr('id_card_front'),
                    'id_front',
                  ),
                if (_idCardBack != null || _idCardBackBytes != null)
                  _buildDocumentPreview(
                    _idCardBack,
                    _idCardBackBytes,
                    tr('id_card_back'),
                    'id_back',
                  ),
              ],
            ),
          ],
          _buildActionButtons(),
        ],
      ),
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
    String subtitle = tr('identity_verification_subtitle');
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

  Widget _buildImagePicker({
    required String? imageUrl,
    required String label,
    required File? imageFile,
    required Uint8List? imageBytes,
    required String type,
    bool isIdentity = false,
    bool isMe = false,
  }) {
    final hasImage =
        imageFile != null ||
        imageBytes != null ||
        (imageUrl != null && imageUrl.isNotEmpty);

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
          onTap: () {
            if (hasImage && (imageFile != null || imageBytes != null)) {
              Get.to(
                () => FullScreenImageViewer(
                  imageFile: imageFile,
                  imageBytes: imageBytes,
                  imageUrl: imageUrl,
                ),
              );
            } else if (hasImage && imageUrl != null && imageUrl.isNotEmpty) {
              Get.to(() => FullScreenImageViewer(imageUrl: imageUrl));
            } else {
              _showImageSourceOptions(type);
            }
          },
          child: Container(
            height: isIdentity ? 240 : 300,
            width: double.infinity,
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
                : (imageUrl != null && imageUrl.isNotEmpty)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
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
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                icon: Icon(Icons.edit, size: 16, color: primaryColor),
                label: Text(
                  tr('edit'),
                  style: GoogleFonts.poppins(color: primaryColor, fontSize: 12),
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
            // Only show camera on mobile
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
        }
      });
    }
  }

  Widget _buildDocumentPreview(
    File? imageFile,
    Uint8List? imageBytes,
    String label,
    String type,
  ) {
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
              child: _buildPlatformImage(
                imageFile,
                imageBytes,
                fit: BoxFit.cover,
              ),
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

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 20),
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
    final hasVendorPhoto =
        _vendorPhoto != null ||
        _vendorPhotoBytes != null ||
        widget.userData.ids[0].isNotEmpty;
    final hasIdFront =
        _idCardFront != null ||
        _idCardFrontBytes != null ||
        widget.userData.ids[1].isNotEmpty;
    final hasIdBack =
        _idCardBack != null ||
        _idCardBackBytes != null ||
        widget.userData.ids[2].isNotEmpty;
    final hasChanges =
        _vendorPhoto != null ||
        _idCardFront != null ||
        _idCardBack != null ||
        _vendorPhotoBytes != null ||
        _idCardFrontBytes != null ||
        _idCardBackBytes != null;

    if (!_termsAccepted ||
        !hasVendorPhoto ||
        !hasIdFront ||
        !hasIdBack ||
        !hasChanges) {
      _showErrorSnackBar(tr('no_change_error'));
      return;
    }

    setState(() {
      _isSubmit = true;
    });

    try {
      //NB: Supprimer les ancien photo
      final StorageService storage = StorageService();
      List<String> idsUrls = List.filled(3, "");

      if (_vendorPhoto != null || _vendorPhotoBytes != null) {
        idsUrls[0] = await storage.uploadIdsImage(
          file: kIsWeb ? _vendorPhotoBytes : _vendorPhoto,
          uid: widget.userData.uid,
          type: "vendorPhoto",
        );
        await storage.deleteImageFromUsers(widget.userData.ids[0]);
      } else {
        idsUrls[0] = widget.userData.ids[0];
      }

      if (_idCardFront != null || _idCardFrontBytes != null) {
        idsUrls[1] = await storage.uploadIdsImage(
          file: kIsWeb ? _idCardFrontBytes : _idCardFront,
          uid: widget.userData.uid,
          type: "idCardFront",
        );
        await storage.deleteImageFromUsers(widget.userData.ids[1]);
      } else {
        idsUrls[1] = widget.userData.ids[1];
      }

      if (_idCardBack != null || _idCardBackBytes != null) {
        idsUrls[2] = await storage.uploadIdsImage(
          file: kIsWeb ? _idCardBackBytes : _idCardBack,
          uid: widget.userData.uid,
          type: "idCardBack",
        );
        await storage.deleteImageFromUsers(widget.userData.ids[2]);
      } else {
        idsUrls[2] = widget.userData.ids[2];
      }

      final db = DatabaseService(widget.userData.uid);
      await db.updateDataOfValue("ids", idsUrls);
      await AdminService().pendingUser(widget.userData, isFormUser: true);

      Navigator.pop(context);
    } catch (e) {
      _showErrorSnackBar('${tr('error_occurred')}: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmit = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    NotificationExtension.showGetXNotification(
      message: message,
      type: NotificationType.error,
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String? imageUrl;
  final File? imageFile;
  final Uint8List? imageBytes;

  const FullScreenImageViewer({
    super.key,
    this.imageUrl,
    this.imageFile,
    this.imageBytes,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(),
        body: GestureDetector(
          onTap: () => Get.back(),
          child: Center(
            child: InteractiveViewer(
              panEnabled: true,
              minScale: 1.0,
              maxScale: 4.0,
              child: _buildImage(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (kIsWeb && imageBytes != null) {
      return Image.memory(imageBytes!);
    } else if (!kIsWeb && imageFile != null) {
      return Image.file(imageFile!);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.contain,
        placeholder: (context, url) =>
            Center(child: CircularProgressIndicator(color: Color(0xFF77CAF2))),
        errorWidget: (context, url, error) =>
            Icon(Icons.broken_image, color: Colors.grey[400]!),
        fadeInDuration: Duration(milliseconds: 300),
      );
    }
    return Icon(Icons.broken_image, color: Colors.grey[400]!);
  }
}
