import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Controllers/statsService.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/message.dart';
import 'package:kasuwa/Models/review.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/Auth/loginScreen.dart';
import 'package:kasuwa/Views/chats/chatScreen.dart';
import 'package:kasuwa/Views/components/marketDetailScreen.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax/iconsax.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:kasuwa/config/appTheme.dart';

class ProductScreen extends StatefulWidget {
  final Announce announce;
  final List<Announce> allAnnounces;
  final List<Announce> relatedProducts;
  final Market market;
  final AppUserData? userData;
  final bool isBlocked;
  final bool isMarketBlocked;

  const ProductScreen({
    super.key,
    required this.announce,
    required this.allAnnounces,
    required this.relatedProducts,
    required this.market,
    required this.userData,
    this.isBlocked = false,
    this.isMarketBlocked = false,
  });

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen>
    with WidgetsBindingObserver {
  final List<Map<String, String>> _states = [
    // {'value': 'all', 'label': 'all_conditions'},
    {'value': 'new', 'label': 'new_condition'},
    {'value': 'like_new', 'label': 'like_new_condition'},
    {'value': 'good', 'label': 'good_condition'},
    {'value': 'second_hand', 'label': 'second_hand_condition'},
    {'value': 'for_parts', 'label': 'for_parts_condition'},
    {'value': 'fresh', 'label': 'fresh_condition'},
    {'value': 'expired', 'label': 'expired_condition'},
  ];

  int _currentPage = 0;
  late final PageController _pageController;
  late bool _isFavorite;
  bool _userLeftForCallOrMessage = false;
  bool _canShowReviewDialog = false;
  String formatPhoneNumber = "";
  AppUserData? ownerData;

  @override
  void initState() {
    super.initState();
    formatterPhoneNumber(widget.market.phoneNumber);
    updataOwnerData();
    _pageController = PageController(viewportFraction: 0.95);
    WidgetsBinding.instance.addObserver(this);
    _isFavorite =
        widget.userData?.favorite.announces.contains(widget.announce.id) ??
        false;
    incrementViews();
  }

  void updataOwnerData() async {
    ownerData = await DatabaseService(widget.market.ownerId).getUserData();
  }

  void incrementViews() async {
    if (widget.userData?.marketId != widget.market.id) {
      await StatsService().incrementAnnounceViews(
        widget.announce.id,
        widget.market.id,
      );
    }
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
  void didUpdateWidget(ProductScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userData != oldWidget.userData) {
      setState(() {
        _isFavorite =
            widget.userData?.favorite.announces.contains(widget.announce.id) ??
            false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        _userLeftForCallOrMessage) {
      _canShowReviewDialog = true;
    } else if (state == AppLifecycleState.resumed && _canShowReviewDialog) {
      if (mounted) {
        _showReviewPrompt();
        _canShowReviewDialog = false;
        _canShowReviewDialog = false;
      }
    }
  }

  DateTime? _lastActionTime;
  bool _isProcessing = false;

  Future<void> _launchPhoneCall(String phoneNumber) async {
    final now = DateTime.now();
    if (_lastActionTime != null &&
        now.difference(_lastActionTime!) < const Duration(seconds: 2)) {
      return;
    }

    setState(() {
      _lastActionTime = now;
      _isProcessing = true;
    });

    final url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      if (widget.userData == null ||
          widget.userData!.marketId != widget.market.id) {
        _userLeftForCallOrMessage = true;
      }
      await launchUrl(url);
    } else {
      _userLeftForCallOrMessage = false;

      NotificationExtension.showGetXNotification(
        message: tr('call_failed'),
        type: NotificationType.error,
      );
    }

    setState(() => _isProcessing = false);
  }

  void _shareAnnounce(String announceId) {
    const baseUrl = 'https://marche-express-ne.web.app';
    final url = '$baseUrl/announce/$announceId';

    Share.share(
      'Découvrez ${widget.announce.title} sur Marché Express : $url',
      subject: 'Annonce Marché Express',
    );
  }

  // Future<void> _launchWhatsApp(String phoneNumber) async {
  //   final now = DateTime.now();
  //   if (_lastActionTime != null &&
  //       now.difference(_lastActionTime!) < const Duration(seconds: 2)) {
  //     return;
  //   }

  //   setState(() {
  //     _lastActionTime = now;
  //     _isProcessing = true;
  //   });

  //   final whatsappUrl = Uri.parse('https://wa.me/$phoneNumber');
  //   if (await canLaunchUrl(whatsappUrl)) {
  //     if (widget.userData == null ||
  //         widget.userData!.marketId != widget.market.id) {
  //       _userLeftForCallOrMessage = true;
  //     }
  //     await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
  //   } else {
  //     _userLeftForCallOrMessage = false;

  //     NotificationExtension.showGetXNotification(
  //       message: tr('whatsapp_error'),
  //       type: NotificationType.warning,
  //     );
  //   }

  //   setState(() => _isProcessing = false);
  // }

  Future<void> _launchWhatsApp(String phoneNumber) async {
    final now = DateTime.now();
    if (_lastActionTime != null &&
        now.difference(_lastActionTime!) < const Duration(seconds: 2)) {
      return;
    }

    setState(() {
      _lastActionTime = now;
      _isProcessing = true;
    });

    try {
      final productLink =
          'https://marche-express-ne.web.app/announce/${widget.announce.id}';

      final whatsappUrl = Uri.parse(
        'https://wa.me/$phoneNumber?text=${Uri.encodeComponent('$productLink\n\n')}',
      );

      if (await canLaunchUrl(whatsappUrl)) {
        if (widget.userData == null ||
            widget.userData!.marketId != widget.market.id) {
          _userLeftForCallOrMessage = true;
        }
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        _userLeftForCallOrMessage = false;

        NotificationExtension.showGetXNotification(
          message: tr('whatsapp_error'),
          type: NotificationType.warning,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: 'Erreur: ${e.toString()}',
        type: NotificationType.error,
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showReviewPrompt() {
    double rating = 0.0;
    String reviewText = '';
    bool isSubmitting = false;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dialogWidth),
          child: AlertDialog(
            scrollable: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: primaryColor.withOpacity(0.3), width: 1),
            ),
            content: StatefulBuilder(
              builder: (context, setState) {
                return PopScope(
                  canPop: !isSubmitting,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop && isSubmitting) {
                      NotificationExtension.showGetXNotification(
                        message: tr('please_wait_sending'),
                        type: NotificationType.warning,
                      );
                    }
                  },
                  child: SizedBox(
                    width: double.maxFinite,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Icon(
                            Icons.star_rate_rounded,
                            size: 40,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('rate_the_shop'),
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: textPrimaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),

                        Text(
                          tr('share_experience'),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: textSecondaryColor,
                          ),
                        ),
                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBackgroundColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Text(
                                tr('your_rating'),
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimaryColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              RatingBar.builder(
                                initialRating: rating,
                                minRating: 1,
                                direction: Axis.horizontal,
                                allowHalfRating: true,
                                itemCount: 5,
                                itemSize: 36,
                                itemPadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                itemBuilder: (context, _) =>
                                    Icon(Icons.star, color: primaryColor),
                                onRatingUpdate: (r) {
                                  setState(() {
                                    rating = r;
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _getRatingText(rating),
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: rating >= 4
                                      ? Colors.green
                                      : rating >= 3
                                      ? Colors.orange
                                      : Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBackgroundColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('your_rating'),
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimaryColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                maxLines: 3,
                                maxLength: 500,
                                decoration: InputDecoration(
                                  hintText: tr('share_shop_experience'),
                                  hintStyle: GoogleFonts.poppins(
                                    color: textSecondaryColor.withOpacity(0.7),
                                    fontSize: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  filled: true,
                                  fillColor: darkColor,
                                  contentPadding: const EdgeInsets.all(16),
                                ),
                                style: GoogleFonts.poppins(
                                  color: textPrimaryColor,
                                  fontSize: 14,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    reviewText = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '${reviewText.length}/500',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: textSecondaryColor.withOpacity(0.7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () {
                                        Navigator.pop(context);
                                      },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: BorderSide(
                                    color: textSecondaryColor.withOpacity(0.3),
                                  ),
                                ),
                                child: Text(
                                  tr('cancel'),
                                  style: GoogleFonts.poppins(
                                    color: textSecondaryColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: !isSubmitting
                                    ? rating > 0
                                          ? () async {
                                              setState(() {
                                                isSubmitting = true;
                                              });

                                              await Future.delayed(
                                                const Duration(seconds: 1),
                                              );

                                              await _submitReview(
                                                rating,
                                                reviewText,
                                              );

                                              setState(() {
                                                isSubmitting = false;
                                              });

                                              Navigator.pop(context);
                                              _showConfirmation();
                                            }
                                          : null
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: textPrimaryColor,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 3,
                                ),
                                child: isSubmitting
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: textPrimaryColor,
                                        ),
                                      )
                                    : Text(
                                        tr('submit'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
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
          ),
        );
      },
    );
  }

  String _getRatingText(double rating) {
    if (rating >= 4.5) return tr('excellent');
    if (rating >= 4.0) return tr('very_good');
    if (rating >= 3.0) return tr('good');
    if (rating >= 2.0) return tr('average');
    return tr('needs_improvement');
  }

  Future<void> _submitReview(double rating, String reviewText) async {
    try {
      await MarketService().addReview(
        widget.market.id,
        Review(
          userId: widget.userData?.uid ?? '',
          rating: rating,
          comment: reviewText,
          createdAt: DateTime.now(),
          isAnonymous: widget.userData != null ? false : true,
        ),
      );

      NotificationExtension.showGetXNotification(
        message: tr('thanks_for_feedback'),
        type: NotificationType.success,
      );
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: 'Erreur: $e',
        type: NotificationType.error,
      );
    }
  }

  void _showConfirmation() {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        // backgroundColor: darkColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dialogWidth),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle,
                    size: 50,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  tr('thank_you'),
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('review_submitted'),
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: textSecondaryColor,
                    // textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: textPrimaryColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    tr('close'),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageCarousel(List<String> images) {
    if (images.isEmpty) {
      return Container(
        color: Color(0xFF0C1E2C),
        height: 300,
        child: Center(
          child: Icon(
            Icons.image_not_supported,
            size: 60,
            color: Colors.grey[400],
          ),
        ),
      );
    }

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: images.length,
          onPageChanged: (i) => setState(() => _currentPage = i),
          itemBuilder: (context, i) {
            return AnimatedScale(
              scale: _currentPage == i ? 1.0 : 0.95,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 30,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: GestureDetector(
                    onTap: () => _showFullScreenImage(images, i),
                    child: Hero(
                      tag: 'image_${images[i]}',
                      child: CachedNetworkImage(
                        imageUrl: images[i],
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: const Color(0xFFFFFFFF),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF77CAF2),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.black,
                          child: const Center(
                            child: Icon(
                              Icons.error,
                              color: Colors.red,
                              size: 50,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        Positioned(
          top: 40,
          left: 22,
          child: GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(Icons.arrow_back_ios_new, color: textPrimaryColor),
            ),
          ),
        ),
        Positioned(
          top: 40,
          right: 22,
          child: Column(
            children: [
              GestureDetector(
                onTap: () async {
                  if (widget.userData == null) {
                    NotificationExtension.showGetXNotification(
                      message: tr('connect_to_add_favorites'),
                      type: NotificationType.warning,
                      actionLabel: tr('login'),
                      closeNavigation: false,
                      onAction: () {
                        Get.to(() => const LoginScreen());
                      },
                    );
                    return;
                  }

                  final db = DatabaseService(widget.userData!.uid);
                  setState(() => _isFavorite = !_isFavorite);

                  try {
                    if (_isFavorite) {
                      await db.addAnnounceInFavorite(widget.announce.id);
                    } else {
                      await db.removeAnnounceInFavorite(widget.announce.id);
                    }
                  } catch (e) {
                    setState(() => _isFavorite = !_isFavorite);

                    NotificationExtension.showGetXNotification(
                      message: tr('error_occurred'),
                      type: NotificationType.error,
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Colors.red : textPrimaryColor,
                  ),
                ),
              ),

              const SizedBox(height: 10),
              if (!widget.isBlocked)
                GestureDetector(
                  onTap: () {
                    _shareAnnounce(widget.announce.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(Iconsax.share, color: textPrimaryColor),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          bottom: 10,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(images.length, (i) {
              final isActive = _currentPage == i;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 5),
                height: 8,
                width: isActive ? 24 : 10,
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF77CAF2) : Colors.grey[700],
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  void _showFullScreenImage(List<String> imageUrls, int initialIndex) {
    Get.to(
      () => FullScreenImageViewer(
        imageUrls: imageUrls,
        initialIndex: initialIndex,
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFF77CAF2).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: Color(0xFF77CAF2)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(title),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: Colors.grey[400],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textPrimaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');
    final announce = widget.announce;
    final market = widget.market;
    final formattedPrice = formatter.format(announce.price);
    Map<String, String> state = _states.firstWhere(
      (s) => s['value'] == announce.state,
    );

    return SafeArea(
      top: false,
      child: Scaffold(
        body: Column(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: _buildImageCarousel(announce.imageUrls),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Color(0xFF0C1E2C),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  announce.title,
                                  style: GoogleFonts.poppins(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimaryColor,
                                  ),
                                ),
                              ),
                              if (announce.isNegotiable)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Color(0xFF4CAF50).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Color(0xFF4CAF50),
                                    ),
                                  ),
                                  child: Text(
                                    tr('negotiable'),
                                    style: GoogleFonts.poppins(
                                      color: Color(0xFF4CAF50),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '$formattedPrice FCFA',
                            style: GoogleFonts.poppins(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF77CAF2),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Color(0xFF0C1E2C),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Color(0xFF77CAF2),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                tr('product_details'),
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimaryColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            Icons.calendar_today,
                            tr('publish_date'),
                            announce.createdAt.toString().substring(0, 10),
                          ),
                          _buildDetailRow(
                            Icons.auto_awesome,
                            tr('condition'),
                            tr(state['label'] as String),
                          ),
                          _buildDetailRow(
                            Icons.category,
                            tr('category'),
                            tr(announce.category),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (announce.description.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Color(0xFF0C1E2C),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.description,
                                  color: Color(0xFF77CAF2),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  tr('description'),
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              announce.description,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                height: 1.6,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C1E2C),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: textPrimaryColor.withOpacity(0.1),
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline,
                                color: const Color(0xFF77CAF2),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                tr('seller'),
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimaryColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () {
                              Get.to(
                                () => MarketDetailScreen(
                                  market: widget.market,
                                  allMarkets: [widget.market],
                                  allAnnounces: widget.allAnnounces,
                                  products: widget.relatedProducts,
                                  userData: widget.userData,
                                  isBlocked: widget.isMarketBlocked,
                                  index: 1,
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0C1E2C),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(
                                    0xFF77CAF2,
                                  ).withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [
                                              const Color(
                                                0xFF77CAF2,
                                              ).withOpacity(0.7),
                                              const Color(0xFF77CAF2),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFFFFFFFF),
                                          border: Border.all(
                                            color: textPrimaryColor,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.3,
                                              ),
                                              blurRadius: 10,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: market.logo.isNotEmpty
                                              ? CachedNetworkImage(
                                                  imageUrl: market.logo,
                                                  fit: BoxFit.cover,
                                                  placeholder: (context, url) =>
                                                      const CircularProgressIndicator(
                                                        color: Color(
                                                          0xFF77CAF2,
                                                        ),
                                                      ),
                                                  errorWidget:
                                                      (
                                                        context,
                                                        url,
                                                        error,
                                                      ) => Icon(
                                                        Icons.store,
                                                        color: textPrimaryColor,
                                                      ),
                                                )
                                              : Icon(
                                                  Icons.store,
                                                  color: textPrimaryColor,
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 16),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          market.name,
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: textPrimaryColor,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),

                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              size: 14,
                                              color: Color(0xFF77CAF2),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                market.localization,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 13,
                                                  color: Colors.white70,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),

                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.phone_outlined,
                                              size: 14,
                                              color: Color(0xFF77CAF2),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                formatPhoneNumber,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 13,
                                                  color: Colors.white70,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),

                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.category_outlined,
                                              size: 14,
                                              color: Color(0xFF77CAF2),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF77CAF2,
                                                ).withOpacity(0.15),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                tr(market.category),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: const Color(
                                                    0xFF77CAF2,
                                                  ),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  const Icon(
                                    Icons.chevron_right,
                                    color: Color(0xFF77CAF2),
                                    size: 28,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: _buildEnhancedContactSection(),
      ),
    );
  }

  void _openChat() {
    if (widget.userData == null) {
      NotificationExtension.showGetXNotification(
        message: tr('connect_to_chat'),
        type: NotificationType.warning,
        actionLabel: tr('login'),
        closeNavigation: false,
        onAction: () {
          Get.to(() => const LoginScreen());
        },
      );
      return;
    }

    if (widget.userData?.marketId == widget.market.id) {
      NotificationExtension.showGetXNotification(
        message: tr('can_chat_yourself'),
        type: NotificationType.error,
      );
      return;
    }

    if (ownerData == null) {
      NotificationExtension.showGetXNotification(
        message: tr('vendor_unavailable'),
        type: NotificationType.error,
      );
      return;
    }

    Get.to(
      () => ChatDetailScreen(
        userData: widget.userData,
        allAnnounces: widget.allAnnounces,
        allMarkets: [widget.market],
        announceId: widget.announce.id,
        otherUserData: AppUserDataResponse(
          userData: ownerData!,
          market: widget.market,
        ),
      ),
    );
  }

  Widget _buildEnhancedContactSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1E2C),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: textPrimaryColor.withOpacity(0.1),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.contact_phone_rounded, size: 20, color: primaryColor),
              const SizedBox(width: 8),
              Text(
                "Intéressé ?",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),

          Row(
            children: [
              _buildEnhancedActionButton(
                icon: Icons.phone_rounded,
                tooltip: tr('call'),
                color: primaryColor,
                onPressed: () => _launchPhoneCall(widget.market.phoneNumber),
              ),
              const SizedBox(width: 5),
              _buildEnhancedActionButton(
                icon: Icons.message_rounded,
                tooltip: tr('message'),
                color: accentColor,
                onPressed: () => _openChat(),
              ),
              const SizedBox(width: 5),
              _buildEnhancedActionButton(
                icon: FontAwesomeIcons.whatsapp,
                tooltip: tr('whatsApp'),
                color: const Color(0xFF25D366),
                onPressed: () => _launchWhatsApp(widget.market.phoneNumber),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedActionButton({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: color.withOpacity(0.3), width: 1.5),
            ),
            child: IconButton(
              onPressed: _isProcessing ? null : onPressed,
              icon: icon == FontAwesomeIcons.whatsapp
                  ? FaIcon(FontAwesomeIcons.whatsapp, size: 20, color: color)
                  : Icon(icon, size: 20, color: color),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrls,
    this.initialIndex = 0,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        // backgroundColor: Colors.black,
        body: Stack(
          children: [
            PhotoViewGallery.builder(
              pageController: _pageController,
              itemCount: widget.imageUrls.length,
              builder: (context, index) {
                final String imageUrl = widget.imageUrls[index];
                return PhotoViewGalleryPageOptions.customChild(
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => Container(
                      color: Colors.black,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF77CAF2),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.black,
                      child: const Center(
                        child: Icon(Icons.error, color: Colors.red, size: 50),
                      ),
                    ),
                  ),
                  initialScale: PhotoViewComputedScale.contained,
                  minScale: PhotoViewComputedScale.contained * 0.8,
                  maxScale: PhotoViewComputedScale.covered * 2,
                  heroAttributes: PhotoViewHeroAttributes(
                    tag: 'imageHero-$index',
                  ),
                );
              },
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              backgroundDecoration: const BoxDecoration(color: Colors.black),
              scrollPhysics: const BouncingScrollPhysics(),
              loadingBuilder: (context, event) => Center(
                child: SizedBox(
                  width: 20.0,
                  height: 20.0,
                  child: CircularProgressIndicator(
                    value: event == null
                        ? null
                        : event.cumulativeBytesLoaded /
                              event.expectedTotalBytes!,
                    color: const Color(0xFF77CAF2),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 50,
              left: 20,
              child: GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, color: textPrimaryColor, size: 28),
                ),
              ),
            ),
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.imageUrls.length, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4.0),
                    height: 8.0,
                    width: _currentIndex == index ? 24.0 : 8.0,
                    decoration: BoxDecoration(
                      color: _currentIndex == index
                          ? const Color(0xFF77CAF2)
                          : textPrimaryColor.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
