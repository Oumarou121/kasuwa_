import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:kasuwa/Controllers/databaseConfig.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/configuration.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class ConfigPage extends StatefulWidget {
  final Configuration currentConfig;
  final ConfigService configService;

  const ConfigPage({
    super.key,
    required this.currentConfig,
    required this.configService,
  });

  @override
  _ConfigPageState createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late bool _isInMaintenance;
  late bool _forceUpdate;
  late TextEditingController _adminNumberController;
  late TextEditingController _androidVersionController;
  late TextEditingController _iosVersionController;
  late TextEditingController _updateMessageController;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _isInMaintenance = widget.currentConfig.isInMaintenance;
    _forceUpdate = widget.currentConfig.forceUpdate;
    _adminNumberController = TextEditingController(
      text: widget.currentConfig.adminNumber,
    );
    _androidVersionController = TextEditingController(
      text: widget.currentConfig.androidLatestVersion,
    );
    _iosVersionController = TextEditingController(
      text: widget.currentConfig.iosLatestVersion,
    );
    _updateMessageController = TextEditingController(
      text: widget.currentConfig.updateMessage,
    );

    // Écouter les changements
    _adminNumberController.addListener(_onFieldChanged);
    _androidVersionController.addListener(_onFieldChanged);
    _iosVersionController.addListener(_onFieldChanged);
    _updateMessageController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  @override
  void dispose() {
    _adminNumberController.dispose();
    _androidVersionController.dispose();
    _iosVersionController.dispose();
    _updateMessageController.dispose();
    super.dispose();
  }

  Future<void> _saveConfig() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    // Validation
    if (_adminNumberController.text.trim().isEmpty) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = tr('required');
      });
      return;
    }

    if (_adminNumberController.text.trim().length < 8) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = tr('invalid_phone_number');
      });
      return;
    }

    if (_androidVersionController.text.trim().isEmpty ||
        _iosVersionController.text.trim().isEmpty) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Les versions sont requises';
      });
      return;
    }

    // Validation format version (ex: 1.0.0)
    final versionRegex = RegExp(r'^\d+\.\d+(\.\d+)?$');
    if (!versionRegex.hasMatch(_androidVersionController.text.trim()) ||
        !versionRegex.hasMatch(_iosVersionController.text.trim())) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Format de version invalide (ex: 1.0.0)';
      });
      return;
    }

    try {
      await widget.configService.updateConfig({
        'isInMaintenance': _isInMaintenance,
        'adminNumber': _adminNumberController.text,
        'android_latest_version': _androidVersionController.text.trim(),
        'ios_latest_version': _iosVersionController.text.trim(),
        'force_update': _forceUpdate,
        'update_message': _updateMessageController.text.trim(),
      });

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _hasChanges = false;
        });

        NotificationExtension.showGetXNotification(
          message: tr('configuration_update_success'),
          type: NotificationType.success,
        );

        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() {
        _errorMessage = '${tr('unexpected_error')}: ${e.toString()}';
        _isSubmitting = false;
      });
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cardBackgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Modifications non enregistrées',
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Vous avez des modifications non enregistrées. Voulez-vous vraiment quitter ?',
          style: GoogleFonts.poppins(color: textSecondaryColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Annuler',
              style: GoogleFonts.poppins(color: textSecondaryColor),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Quitter',
              style: GoogleFonts.poppins(color: errorColor),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Widget _buildPhoneField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    final phone = PhoneNumber.parse(widget.currentConfig.adminNumber);
    final initialCountryIso = phone.isoCode.name;
    final initialNumber = phone.nsn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w600,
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
            filled: true,
            fillColor: cardBackgroundColor,
            hintText: tr('admin_number'),
            hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
            prefixIcon: Icon(icon, color: primaryColor, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: darkColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: darkColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          style: GoogleFonts.poppins(color: textPrimaryColor),
          keyboardType: TextInputType.phone,
          languageCode: 'fr',
          enabled: !_isSubmitting,
          onChanged: (phone) {
            controller.text = phone.completeNumber;
            _onFieldChanged();
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLines,
    List<TextInputFormatter>? inputFormatters,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: !_isSubmitting,
          style: GoogleFonts.poppins(color: textPrimaryColor),
          keyboardType: keyboardType,
          maxLines: maxLines ?? 1,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            filled: true,
            fillColor: cardBackgroundColor,
            hintText: hint,
            hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
            prefixIcon: Icon(icon, color: primaryColor, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: darkColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: darkColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    Color? iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value ? primaryColor.withOpacity(0.3) : darkColor,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (iconColor ?? primaryColor).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor ?? primaryColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: textPrimaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    color: textSecondaryColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: _isSubmitting
                ? null
                : (val) {
                    onChanged(val);
                    _onFieldChanged();
                  },
            activeThumbColor: iconColor ?? primaryColor,
            activeTrackColor: (iconColor ?? primaryColor).withOpacity(0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 22),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting && !_hasChanges,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: darkColor,
        appBar: AppBar(
          backgroundColor: cardBackgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: textPrimaryColor),
            onPressed: _isSubmitting
                ? null
                : () async {
                    if (_hasChanges) {
                      final shouldPop = await _onWillPop();
                      if (shouldPop && mounted) {
                        Navigator.of(context).pop();
                      }
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
          ),
          title: Text(
            tr('app_configuration'),
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (_hasChanges)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  onPressed: _isSubmitting ? null : _saveConfig,
                  icon: Icon(
                    Iconsax.tick_circle,
                    color: primaryColor,
                    size: 20,
                  ),
                  label: Text(
                    tr('save'),
                    style: GoogleFonts.poppins(
                      color: primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Message d'erreur
                  if (_errorMessage != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: errorColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: errorColor.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: errorColor,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.poppins(
                                color: errorColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Section Paramètres généraux
                  _buildSectionHeader('Paramètres généraux', Iconsax.setting_2),

                  // Mode maintenance
                  _buildSwitchCard(
                    title: tr('maintenance_mode'),
                    subtitle: 'Bloquer l\'accès à l\'application',
                    value: _isInMaintenance,
                    onChanged: (value) {
                      setState(() => _isInMaintenance = value);
                    },
                    icon: Iconsax.shield_tick,
                    iconColor: _isInMaintenance ? Colors.orange : primaryColor,
                  ),

                  const SizedBox(height: 12),

                  // Numéro admin
                  _buildPhoneField(
                    controller: _adminNumberController,
                    label: tr('market_phone_number'),
                    icon: Iconsax.call,
                  ),

                  const SizedBox(height: 24),

                  // Section Mises à jour
                  _buildSectionHeader(
                    'Gestion des mises à jour',
                    Iconsax.refresh,
                  ),

                  // Force Update
                  _buildSwitchCard(
                    title: 'Forcer la mise à jour',
                    subtitle: 'Obliger les utilisateurs à mettre à jour',
                    value: _forceUpdate,
                    onChanged: (value) {
                      setState(() => _forceUpdate = value);
                    },
                    icon: Iconsax.warning_2,
                    iconColor: _forceUpdate ? Colors.red : primaryColor,
                  ),

                  const SizedBox(height: 16),

                  // Version Android
                  _buildTextField(
                    controller: _androidVersionController,
                    label: 'Version Android',
                    icon: Icons.android,
                    hint: 'ex: 1.0.0',
                    keyboardType: TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Version iOS
                  _buildTextField(
                    controller: _iosVersionController,
                    label: 'Version iOS',
                    icon: Icons.apple,
                    hint: 'ex: 1.0.0',
                    keyboardType: TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Message de mise à jour
                  _buildTextField(
                    controller: _updateMessageController,
                    label: 'Message de mise à jour',
                    icon: Iconsax.message_text,
                    hint: 'Message affiché aux utilisateurs',
                    maxLines: 3,
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),

            // Bouton fixe en bas
            if (_hasChanges)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardBackgroundColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _saveConfig,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: textPrimaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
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
                            '${tr('save')} les modifications',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
