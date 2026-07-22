import 'dart:io';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;

class AddAnnounceScreen extends StatefulWidget {
  final String ownerId;
  final String marketId;
  final String status;
  final String statusInfos;
  const AddAnnounceScreen({
    super.key,
    required this.ownerId,
    required this.marketId,
    required this.status,
    required this.statusInfos,
  });
  @override
  State<AddAnnounceScreen> createState() => _AddAnnounceScreenState();
}

class _AddAnnounceScreenState extends State<AddAnnounceScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  bool _isNegotiable = false;
  String _selectedState = tr('new');
  String _selectedCategory = '';
  String _selectedCategoryText = tr('selectionnez_categorie');

  File? _mainImage;
  final List<File> _secondaryImages = [];

  Uint8List? _mainImageBytes;
  final List<Uint8List> _secondaryImagesBytes = [];

  bool _isSubmit = false;
  final List<Map<String, String>> _states = [
    {'value': 'new', 'label': 'new_condition'},
    {'value': 'like_new', 'label': 'like_new_condition'},
    {'value': 'good', 'label': 'good_condition'},
    {'value': 'second_hand', 'label': 'second_hand_condition'},
    {'value': 'for_parts', 'label': 'for_parts_condition'},
    {'value': 'fresh', 'label': 'fresh_condition'},
    {'value': 'expired', 'label': 'expired_condition'},
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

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

  Future<void> _pickMainImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _mainImage = File(pickedFile.path);
        _mainImageBytes = bytes;
      });
    }
  }

  Future<void> _pickSecondaryImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      final availableSlots = 5 - _secondaryImages.length;
      if (availableSlots > 0) {
        final filesToAdd = pickedFiles.length > availableSlots
            ? pickedFiles.sublist(0, availableSlots)
            : pickedFiles;

        for (var file in filesToAdd) {
          final bytes = await file.readAsBytes();
          setState(() {
            _secondaryImages.add(File(file.path));
            _secondaryImagesBytes.add(bytes);
          });
        }
      }
    }
  }

  void _removeMainImage() {
    setState(() {
      _mainImage = null;
      _mainImageBytes = null;
    });
  }

  void _removeSecondaryImage(int index) {
    setState(() {
      _secondaryImages.removeAt(index);
      _secondaryImagesBytes.removeAt(index);
    });
  }

  void _promoteToMainImage(int index) {
    setState(() {
      final tempFile = _mainImage;
      final tempBytes = _mainImageBytes;

      _mainImage = _secondaryImages[index];
      _mainImageBytes = _secondaryImagesBytes[index];

      if (tempFile != null) {
        _secondaryImages[index] = tempFile;
        _secondaryImagesBytes[index] = tempBytes!;
      } else {
        _secondaryImages.removeAt(index);
        _secondaryImagesBytes.removeAt(index);
      }
    });
  }

  void _submitAnnounce() async {
    if (_formKey.currentState!.validate()) {
      if (_mainImage == null && _mainImageBytes == null) {
        NotificationExtension.showGetXNotification(
          message: tr('select_image'),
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

      setState(() {
        _isSubmit = true;
      });

      try {
        final List<dynamic> imageUrls = [];

        if (kIsWeb) {
          if (_mainImageBytes != null) {
            imageUrls.add(_mainImageBytes);
          }
          imageUrls.addAll(_secondaryImagesBytes);
        } else {
          if (_mainImage != null) {
            imageUrls.add(_mainImage);
          }
          imageUrls.addAll(_secondaryImages);
        }

        final newAnnounce = await AnnounceService().addAnnounce(
          ownerId: widget.ownerId,
          title: _titleController.text,
          description: _descriptionController.text,
          imageUrls: imageUrls,
          price: double.parse(_priceController.text),
          marketId: widget.marketId,
          isNegotiable: _isNegotiable,
          state: _selectedState,
          category: _selectedCategory,
          status: widget.status,
          statusInfos: widget.statusInfos,
        );
        Get.back(result: newAnnounce);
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
              tr('nouvelle_annonce'),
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
                    child: (_mainImage != null || _mainImageBytes != null)
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: _buildPlatformImage(
                                  _mainImage,
                                  _mainImageBytes,
                                  fit: BoxFit.cover,
                                ),
                              ),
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
                              Positioned(
                                bottom: 10,
                                right: 10,
                                child: IconButton(
                                  icon: const Icon(Icons.delete, size: 24),
                                  color: Colors.red,
                                  onPressed: _removeMainImage,
                                  tooltip: tr('supprimer'),
                                ),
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

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('images_secondaires'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textPrimaryColor,
                        ),
                      ),
                      Text(
                        '${_secondaryImages.length}/5',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: textSecondaryColor,
                        ),
                      ),
                    ],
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
                  if (_secondaryImages.isEmpty)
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
                          for (int i = 0; i < _secondaryImages.length; i++)
                            SizedBox(
                              width: 100,
                              height: 100,
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: _buildPlatformImage(
                                      _secondaryImages[i],
                                      _secondaryImagesBytes[i],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 5,
                                    right: 5,
                                    child: Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.star,
                                            size: 18,
                                          ),
                                          color: Colors.amber,
                                          onPressed: () =>
                                              _promoteToMainImage(i),
                                          tooltip: tr('definir_principale'),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete,
                                            size: 18,
                                          ),
                                          color: Colors.red,
                                          onPressed: () =>
                                              _removeSecondaryImage(i),
                                          tooltip: tr('supprimer'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (_secondaryImages.length < 5)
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
                        return tr('required');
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
                    onPressed: _isSubmit ? null : _submitAnnounce,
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
                            tr('publier_annonce'),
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
    if (_selectedCategory.isEmpty) {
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

    final selectedCat = categories.firstWhere(
      (cat) => cat['label'] == _selectedCategory,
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
