import 'dart:io';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class EditAnnounceScreen extends StatefulWidget {
  final Announce announce;
  const EditAnnounceScreen({super.key, required this.announce});
  @override
  State<EditAnnounceScreen> createState() => _EditAnnounceScreenState();
}

class _EditAnnounceScreenState extends State<EditAnnounceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late bool _isNegotiable;
  late String _selectedState;
  late String _selectedCategory;
  final List<String> _existingImageUrls = [];

  final List<File> _newImages = [];
  File? _newMainImage;

  final List<Uint8List> _newImagesBytes = [];
  Uint8List? _newMainImageBytes;

  final List<String> _removedImageUrls = [];
  String? _removedMainImageUrl;
  bool _isSubmit = false;
  final StorageService _storage = StorageService();
  String _selectedCategoryText = tr('electronics');
  final List<Map<String, String>> _states = [
    {'value': 'new', 'label': 'new_condition'},
    {'value': 'like_new', 'label': 'like_new_condition'},
    {'value': 'good', 'label': 'good_condition'},
    {'value': 'second_hand', 'label': 'second_hand_condition'},
    {'value': 'for_parts', 'label': 'for_parts_condition'},
    {'value': 'fresh', 'label': 'fresh_condition'},
    {'value': 'expired', 'label': 'expired_condition'},
  ];

  final uuid = Uuid();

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
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.announce.title);
    _descriptionController = TextEditingController(
      text: widget.announce.description,
    );
    _priceController = TextEditingController(
      text: widget.announce.price.toStringAsFixed(0),
    );
    _isNegotiable = widget.announce.isNegotiable;
    _selectedState = widget.announce.state;
    _selectedCategory = widget.announce.category;
    final selectedCat = categories.firstWhere(
      (cat) => cat['label'] == _selectedCategory,
      orElse: () => categories[0],
    );

    _selectedCategoryText = tr(selectedCat['label_key'] as String);

    if (widget.announce.imageUrls.isNotEmpty) {
      _existingImageUrls.addAll(widget.announce.imageUrls.sublist(1));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  String uniqueImageName(String prefix) {
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}';
  }

  Future<void> _pickMainImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        if (widget.announce.imageUrls.isNotEmpty) {
          _removedMainImageUrl = widget.announce.imageUrls.first;
        }
        _newMainImage = File(pickedFile.path);
        _newMainImageBytes = bytes;
      });
    }
  }

  Future<void> _pickSecondaryImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      for (var file in pickedFiles) {
        final bytes = await file.readAsBytes();
        setState(() {
          _newImages.add(File(file.path));
          _newImagesBytes.add(bytes);
        });
      }
    }
  }

  void _removeMainImage() {
    setState(() {
      if (widget.announce.imageUrls.isNotEmpty) {
        _removedMainImageUrl = widget.announce.imageUrls.first;
      }
      _newMainImage = null;
      _newMainImageBytes = null;
    });
  }

  void _removeExistingImage(String imageUrl) {
    setState(() {
      _existingImageUrls.remove(imageUrl);
      _removedImageUrls.add(imageUrl);
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
      _newImagesBytes.removeAt(index);
    });
  }

  void _updateAnnounce() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory.isEmpty) {
        NotificationExtension.showGetXNotification(
          message: tr('select_category'),
          type: NotificationType.warning,
        );
        return;
      }

      final bool hasMainImage =
          _newMainImage != null ||
          _newMainImageBytes != null ||
          (widget.announce.imageUrls.isNotEmpty &&
              _removedMainImageUrl == null);

      if (!hasMainImage) {
        NotificationExtension.showGetXNotification(
          message: tr('select_image'),
          type: NotificationType.warning,
        );
        return;
      }

      setState(() {
        _isSubmit = true;
      });

      try {
        final List<String> updatedImageUrls = [];

        if (_newMainImage != null || _newMainImageBytes != null) {
          String img = await _storage.uploadAnnounceImage(
            file: kIsWeb ? _newMainImageBytes : _newMainImage,
            marketId: widget.announce.marketId,
            announceId: widget.announce.id,
            name: 'image0',
          );
          updatedImageUrls.add(img);
        } else if (widget.announce.imageUrls.isNotEmpty &&
            _removedMainImageUrl == null) {
          updatedImageUrls.add(widget.announce.imageUrls.first);
        }

        updatedImageUrls.addAll(_existingImageUrls);

        for (int i = 0; i < _newImages.length; i++) {
          String img = await _storage.uploadAnnounceImage(
            file: kIsWeb ? _newImagesBytes[i] : _newImages[i],
            marketId: widget.announce.marketId,
            announceId: widget.announce.id,
            name: 'image${_existingImageUrls.length + i + 1}',
          );
          updatedImageUrls.add(img);
        }

        final updatedAnnounce = Announce(
          id: widget.announce.id,
          title: _titleController.text,
          description: _descriptionController.text,
          imageUrls: updatedImageUrls,
          price: double.parse(_priceController.text),
          marketId: widget.announce.marketId,
          category: _selectedCategory,
          createdAt: widget.announce.createdAt,
          isNegotiable: _isNegotiable,
          status: widget.announce.status,
          statusInfos: widget.announce.statusInfos,
          views: widget.announce.views,
          state: _selectedState,
        );
        await AnnounceService().updateAnnounce(updatedAnnounce);

        for (var imgUrl in _removedImageUrls) {
          await _storage.deleteImageFromMarkets(imgUrl);
        }
        if (_removedMainImageUrl != null) {
          await _storage.deleteImageFromMarkets(_removedMainImageUrl!);
        }

        Get.back(result: updatedAnnounce);
      } catch (e) {
        NotificationExtension.showGetXNotification(
          message: "Erreur: ${e.toString()}",
          type: NotificationType.error,
        );
      } finally {
        if (mounted) {
          setState(() {
            _isSubmit = false;
          });
        }
      }
    }
  }

  Widget _buildImageWidget(String url, {bool isMain = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: url,
        width: isMain ? double.infinity : 100,
        height: isMain ? 200 : 100,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.grey[700],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[800],
          child: const Icon(Icons.error, color: Colors.red),
        ),
      ),
    );
  }

  Widget _buildImageActionButtons(
    String url, {
    bool isMain = false,
    bool isExisting = true,
  }) {
    return Positioned(
      bottom: 5,
      right: 5,
      child: IconButton(
        icon: const Icon(Icons.delete, size: 18),
        color: Colors.red,
        onPressed: () {
          if (isMain) {
            _removeMainImage();
          } else if (isExisting) {
            _removeExistingImage(url);
          }
        },
        tooltip: tr('supprimer'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasMainImage =
        _newMainImage != null ||
        _newMainImageBytes != null ||
        (widget.announce.imageUrls.isNotEmpty && _removedMainImageUrl == null);
    final totalSecondaryImages = _existingImageUrls.length + _newImages.length;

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
              tr('modifier_annonce'),
              style: GoogleFonts.poppins(
                color: textPrimaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            automaticallyImplyLeading: !_isSubmit,
            iconTheme: IconThemeData(color: textPrimaryColor),
          ),
          body: Form(
            key: _formKey,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                children: [
                  Text(
                    tr('categorie_produit'),
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('selectionnez_categorie'),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: textSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 15),
                  _buildCategoryField(),
                  const SizedBox(height: 25),

                  Text(
                    tr('image_principale'),
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('premiere_image_vue'),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: textSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: cardBackgroundColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: hasMainImage
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_newMainImage != null ||
                                  _newMainImageBytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: _buildPlatformImage(
                                    _newMainImage,
                                    _newMainImageBytes,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (widget.announce.imageUrls.isNotEmpty &&
                                  _removedMainImageUrl == null)
                                _buildImageWidget(
                                  widget.announce.imageUrls.first,
                                  isMain: true,
                                ),
                              if (widget.announce.imageUrls.isNotEmpty &&
                                  _removedMainImageUrl == null)
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.8),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      tr('image_principale'),
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: textPrimaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              _buildImageActionButtons(
                                widget.announce.imageUrls.isNotEmpty
                                    ? widget.announce.imageUrls.first
                                    : "",
                                isMain: true,
                                isExisting:
                                    _newMainImage == null &&
                                    _newMainImageBytes == null,
                              ),
                            ],
                          )
                        : Center(
                            child: TextButton.icon(
                              icon: Icon(
                                Icons.add_photo_alternate,
                                color: primaryColor,
                              ),
                              label: Text(
                                tr('ajouter_image_principale'),
                                style: GoogleFonts.poppins(color: primaryColor),
                              ),
                              onPressed: _pickMainImage,
                            ),
                          ),
                  ),
                  const SizedBox(height: 25),
                  Text(
                    tr('images_secondaires'),
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('max_images_secondaires'),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: textSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (totalSecondaryImages == 0)
                    Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: cardBackgroundColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: TextButton.icon(
                          icon: Icon(Icons.add, color: primaryColor),
                          label: Text(
                            tr('ajouter_images_secondaires'),
                            style: GoogleFonts.poppins(color: primaryColor),
                          ),
                          onPressed: _pickSecondaryImages,
                        ),
                      ),
                    )
                  else
                    Container(
                      constraints: const BoxConstraints(minHeight: 100),
                      decoration: BoxDecoration(
                        color: cardBackgroundColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (String url in _existingImageUrls)
                            SizedBox(
                              width: 100,
                              height: 100,
                              child: Stack(
                                children: [
                                  _buildImageWidget(url),
                                  _buildImageActionButtons(
                                    url,
                                    isExisting: true,
                                  ),
                                ],
                              ),
                            ),
                          for (int i = 0; i < _newImages.length; i++)
                            SizedBox(
                              width: 100,
                              height: 100,
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: _buildPlatformImage(
                                      _newImages[i],
                                      _newImagesBytes[i],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 5,
                                    right: 5,
                                    child: IconButton(
                                      icon: const Icon(Icons.delete, size: 18),
                                      color: Colors.red,
                                      onPressed: () => _removeNewImage(i),
                                      tooltip: tr('supprimer'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (totalSecondaryImages < 5)
                            InkWell(
                              onTap: _pickSecondaryImages,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: darkColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: primaryColor),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add,
                                      size: 30,
                                      color: primaryColor,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      tr('ajouter'),
                                      style: GoogleFonts.poppins(
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 25),
                  TextFormField(
                    controller: _titleController,
                    style: GoogleFonts.poppins(color: textPrimaryColor),
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: tr('titre'),
                      labelStyle: GoogleFonts.poppins(
                        color: textSecondaryColor,
                      ),
                      filled: true,
                      fillColor: cardBackgroundColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return tr('titre_obligatoire');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _descriptionController,
                    style: GoogleFonts.poppins(color: textPrimaryColor),
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: tr('description'),
                      labelStyle: GoogleFonts.poppins(
                        color: textSecondaryColor,
                      ),
                      filled: true,
                      fillColor: cardBackgroundColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          style: GoogleFonts.poppins(color: textPrimaryColor),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('prix_fcfa'),
                            labelStyle: GoogleFonts.poppins(
                              color: textSecondaryColor,
                            ),
                            filled: true,
                            fillColor: cardBackgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return tr('required');
                            }

                            final price = double.tryParse(value);
                            if (price == null) {
                              return tr('invalid_number');
                            }

                            if (price > 10000000) {
                              return tr('price_too_high');
                            }

                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: cardBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('negotiable'),
                              style: GoogleFonts.poppins(
                                color: textSecondaryColor,
                              ),
                            ),
                            Switch(
                              value: _isNegotiable,
                              activeThumbColor: primaryColor,
                              onChanged: (value) {
                                setState(() {
                                  _isNegotiable = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedState,
                      dropdownColor: cardBackgroundColor,
                      style: GoogleFonts.poppins(color: textPrimaryColor),
                      decoration: InputDecoration(
                        labelText: tr('etat_produit'),
                        labelStyle: GoogleFonts.poppins(
                          color: textSecondaryColor,
                        ),
                        border: InputBorder.none,
                      ),
                      items: _states.map((state) {
                        return DropdownMenuItem<String>(
                          value: state['value'],
                          child: Text(tr(state['label']!)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedState = value!;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _isSubmit ? null : _updateAnnounce,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
                            tr('save'),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textPrimaryColor,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
      textSecondaryColor: textSecondaryColor,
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
          color: cardBackgroundColor,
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
}
