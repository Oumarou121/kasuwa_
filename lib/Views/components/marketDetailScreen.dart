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
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:kasuwa/Views/mainScreen.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

class MarketDetailScreen extends StatefulWidget {
  final List<Market> allMarkets;
  final Market market;
  final List<Announce> products;
  final List<Announce> allAnnounces;
  final AppUserData? userData;
  final int index;
  final bool isBlocked;

  const MarketDetailScreen({
    super.key,
    required this.allMarkets,
    required this.market,
    required this.allAnnounces,
    required this.products,
    required this.userData,
    required this.index,
    this.isBlocked = false,
  });
  @override
  State<MarketDetailScreen> createState() => _MarketDetailScreenState();
}

class _MarketDetailScreenState extends State<MarketDetailScreen>
    with WidgetsBindingObserver {
  late final PageController _bannerController;
  int _currentBannerPage = 0;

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

  late bool isInFavorite;
  bool _userLeftForCallOrMessage = false;
  bool _canShowReviewDialog = false;
  late Market market;
  late List<Announce> products;
  int _announcesPerAdBanner = 4;
  final int announcesPerPage = 24;
  int currentPage = 1;
  String formatPhoneNumber = "";
  AppUserData? ownerData;

  @override
  void initState() {
    super.initState();
    market = widget.market;
    products = widget.products;
    updataOwnerData();
    formatterPhoneNumber(market.phoneNumber);
    WidgetsBinding.instance.addObserver(this);
    isInFavorite =
        widget.userData?.favorite.markets.contains(widget.market.id) ?? false;
    incrementViews();
    _bannerController = PageController();
    _bannerController.addListener(() {
      int nextPage = _bannerController.page?.round() ?? 0;
      if (nextPage != _currentBannerPage) {
        setState(() {
          _currentBannerPage = nextPage;
        });
      }
    });
  }

  void updataOwnerData() async {
    ownerData = await DatabaseService(market.ownerId).getUserData();
  }

  void incrementViews() async {
    if (widget.userData?.marketId != market.id) {
      await StatsService().incrementMarketViews(
        market.id,
        visitorId: widget.userData?.uid,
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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MarketDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userData != oldWidget.userData ||
        widget.market != oldWidget.market ||
        widget.products != oldWidget.products) {
      setState(() {
        isInFavorite =
            widget.userData?.favorite.markets.contains(widget.market.id) ??
            false;
        market = widget.market;
        products = widget.products;
      });
    }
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
      if (widget.userData == null || widget.userData!.marketId != market.id) {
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

  void _shareMarket(String marketId) {
    const baseUrl = 'https://marche-express-ne.web.app';
    final url = '$baseUrl/market/$marketId';

    Share.share(
      'Découvrez la boutique ${widget.market.name} sur Marché Express : $url',
      subject: 'Boutique Marché Express',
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
  //     if (widget.userData == null || widget.userData!.marketId != market.id) {
  //       _userLeftForCallOrMessage = true;
  //     }
  //     await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
  //   } else {
  //     _userLeftForCallOrMessage = false;

  //     NotificationExtension.showGetXNotification(
  //       message: tr('whatsapp_error'),
  //       type: NotificationType.error,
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
      final marketLink =
          'https://marche-express-ne.web.app/market/${market.id}';

      final whatsappUrl = Uri.parse(
        'https://wa.me/$phoneNumber?text=${Uri.encodeComponent('$marketLink\n\n')}',
      );

      if (await canLaunchUrl(whatsappUrl)) {
        if (widget.userData == null || widget.userData!.marketId != market.id) {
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
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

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
        market.id,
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
        type: NotificationType.info,
      );
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: tr('error'),
        type: NotificationType.error,
      );
    }
  }

  void _showConfirmation() {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) => AlertDialog(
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
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Get.offAll(() => MainScreen(initialIndex: widget.index));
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

  Widget _buildEmptyProductsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 60,
              color: textSecondaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              tr('no_products_in_market'),
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: textSecondaryColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyReviewsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 25),
          Icon(
            Icons.comments_disabled_outlined,
            size: 60,
            color: Colors.white70,
          ),
          const SizedBox(height: 16),
          Text(
            tr('no_reviews_yet'),
            style: TextStyle(fontSize: 18, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            tr('be_first_to_review'),
            style: TextStyle(fontSize: 14, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            _buildMarketHeader(),
            _buildMarketContent(),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
        floatingActionButton: _buildEnhancedContactSection(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  Widget _buildEnhancedContactSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: primaryColor.withOpacity(0.3), width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.contact_phone_rounded, size: 18, color: primaryColor),
              const SizedBox(width: 8),
              Text(
                "Contactez-nous",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textPrimaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildEnhancedActionButton(
                icon: Icons.phone_rounded,
                label: tr('call'),
                color: primaryColor,
                onPressed: () => _launchPhoneCall(market.phoneNumber),
              ),
              _buildEnhancedActionButton(
                icon: FontAwesomeIcons.whatsapp,
                label: tr('whatsApp'),
                color: const Color(0xFF25D366),
                onPressed: () => _launchWhatsApp(market.phoneNumber),
              ),
              _buildEnhancedActionButton(
                icon: Icons.message_rounded,
                label: tr('message'),
                color: accentColor,
                onPressed: () => _openChat(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Column(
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
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: textPrimaryColor,
          ),
        ),
      ],
    );
  }

  // Widget _buildEnhancedFloatingActions() {
  //   return Container(
  //     margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: cardBackgroundColor.withOpacity(0.95),
  //       borderRadius: BorderRadius.circular(25),
  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.black.withOpacity(0.3),
  //           blurRadius: 20,
  //           offset: const Offset(0, 5),
  //         ),
  //       ],
  //       border: Border.all(color: primaryColor.withOpacity(0.3), width: 1),
  //     ),
  //     child: Row(
  //       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  //       children: [
  //         _buildEnhancedActionButton(
  //           icon: Icons.phone_rounded,
  //           label: tr('call'),
  //           color: primaryColor,
  //           onPressed: () => _launchPhoneCall(market.phoneNumber),
  //         ),
  //         _buildEnhancedActionButton(
  //           icon: FontAwesomeIcons.whatsapp,
  //           label: tr('whatsApp'),
  //           color: const Color(0xFF25D366),
  //           onPressed: () => _launchWhatsApp(market.phoneNumber),
  //         ),
  //         _buildEnhancedActionButton(
  //           icon: Icons.message_rounded,
  //           label: tr('message'),
  //           color: accentColor,
  //           onPressed: () => _openChat(),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildEnhancedActionButton({
  //   required IconData icon,
  //   required String label,
  //   required Color color,
  //   required VoidCallback onPressed,
  // }) {
  //   return Column(
  //     mainAxisSize: MainAxisSize.min,
  //     children: [
  //       Container(
  //         width: 50,
  //         height: 50,
  //         decoration: BoxDecoration(
  //           color: color.withOpacity(0.15),
  //           borderRadius: BorderRadius.circular(15),
  //           border: Border.all(color: color.withOpacity(0.3), width: 1.5),
  //         ),
  //         child: IconButton(
  //           onPressed: _isProcessing ? null : onPressed,
  //           icon: icon == FontAwesomeIcons.whatsapp
  //               ? FaIcon(FontAwesomeIcons.whatsapp, size: 20, color: color)
  //               : Icon(icon, size: 20, color: color),
  //           padding: EdgeInsets.zero,
  //         ),
  //       ),
  //       const SizedBox(height: 6),
  //       Text(
  //         label,
  //         style: GoogleFonts.poppins(
  //           fontSize: 10,
  //           fontWeight: FontWeight.w500,
  //           color: textPrimaryColor,
  //         ),
  //       ),
  //     ],
  //   );
  // }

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
        announceId: '',
        allAnnounces: widget.allAnnounces,
        otherUserData: AppUserDataResponse(
          userData: ownerData!,
          market: widget.market,
        ),
        userData: widget.userData,
        allMarkets: widget.allMarkets,
      ),
    );
  }

  SliverToBoxAdapter _buildMarketContent() {
    final totalPages = (products.length / announcesPerPage).ceil();
    final start = (currentPage - 1) * announcesPerPage;
    final end = (start + announcesPerPage < products.length)
        ? start + announcesPerPage
        : products.length;
    final pageItems = products.sublist(start, end);
    // final AdBannerManager bannerManager = AdBannerManager(widget.banners);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Market stats
            _buildMarketStatsImproved(),
            const SizedBox(height: 20),

            // Description
            if (market.description.isNotEmpty) ...[
              Text(
                tr('about'),
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                market.description,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: textSecondaryColor,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Contact
            if (market.phoneNumber.isNotEmpty) ...[
              Text(
                tr('contact'),
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBackgroundColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.phone, color: Color(0xFF77CAF2), size: 24),
                    const SizedBox(width: 12),
                    Text(
                      formatPhoneNumber,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: textPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Products header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('shop_products'),
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
                Text(
                  '${products.length} ${tr('products')}',
                  style: GoogleFonts.poppins(
                    color: textSecondaryColor,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Products grid with banners
            if (products.isEmpty)
              _buildEmptyProductsState()
            else
              Column(
                children: List.generate(
                  (pageItems.length / _announcesPerAdBanner).ceil(),
                  (blockIndex) {
                    final blockStart = blockIndex * _announcesPerAdBanner;
                    final blockEnd =
                        (blockStart + _announcesPerAdBanner < pageItems.length)
                        ? blockStart + _announcesPerAdBanner
                        : pageItems.length;
                    final blockItems = pageItems.sublist(blockStart, blockEnd);
                    final screenWidth = MediaQuery.of(context).size.width;
                    final dialogWidth = screenWidth < 500
                        ? (screenWidth * 0.9)
                        : 500.0;
                    debugPrint('blockIndex : $blockIndex');

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final availableWidth = constraints.maxWidth;

                              int columns = 2;
                              _announcesPerAdBanner = 4;
                              if (availableWidth >= 600 &&
                                  availableWidth < 900) {
                                columns = 3;
                                _announcesPerAdBanner = 3;
                              } else if (availableWidth >= 900) {
                                columns = 4;
                                _announcesPerAdBanner = 4;
                              }

                              const spacing = 16.0;
                              final totalSpacing = (columns - 1) * spacing;
                              final itemWidth =
                                  (availableWidth - totalSpacing) / columns;

                              return Wrap(
                                spacing: spacing,
                                runSpacing: spacing,
                                children: blockItems.map((product) {
                                  return SizedBox(
                                    width: itemWidth,
                                    child: _buildProductCard(product),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ),
                        if (blockIndex <
                            (pageItems.length / _announcesPerAdBanner).ceil() -
                                1)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Align(
                              alignment: Alignment.center,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: dialogWidth,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),

            // Pagination controls
            if (totalPages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: currentPage > 1
                        ? () => setState(() => currentPage--)
                        : null,
                  ),
                  Text('$currentPage / $totalPages'),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: currentPage < totalPages
                        ? () => setState(() => currentPage++)
                        : null,
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // Reviews
            FutureBuilder<List<ReviewWithUser>>(
              future: getReviewWithUserInfo(market.reviews),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Text('Erreur: ${snapshot.error}');
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyReviewsState();
                }

                final reviewsWithUser = snapshot.data!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('customer_reviews'),
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: textPrimaryColor,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showAllReviews(reviewsWithUser),
                          child: Text(
                            '${tr('see_all')} (${reviewsWithUser.length})',
                            style: GoogleFonts.poppins(
                              color: primaryColor,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          market.getAverageRating().toStringAsFixed(1),
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RatingBarIndicator(
                              rating: market.getAverageRating(),
                              itemBuilder: (context, _) => Icon(
                                Icons.star,
                                color: primaryColor,
                                size: 18,
                              ),
                              itemCount: 5,
                              itemSize: 18,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${market.getNumberOfComments()} ${tr('reviews')}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: textSecondaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Show first 3 reviews
                    ...reviewsWithUser
                        .take(3)
                        .map((review) => _buildReviewItem(review)),
                    if (reviewsWithUser.length > 3) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => _showAllReviews(reviewsWithUser),
                          child: Text(
                            tr('see_all'),
                            style: GoogleFonts.poppins(
                              color: primaryColor,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showAllReviews(List<ReviewWithUser> reviewsWithUser) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  market.getAverageRating().toStringAsFixed(1),
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                RatingBarIndicator(
                  rating: market.getAverageRating(),
                  itemBuilder: (context, _) =>
                      Icon(Icons.star, color: primaryColor, size: 16),
                  itemCount: 5,
                  itemSize: 16,
                ),
                const SizedBox(height: 16),

                ...[5, 4, 3, 2, 1].map((star) {
                  int count = market.reviews
                      .where((r) => r.rating == star)
                      .length;
                  double percentage = market.reviews.isEmpty
                      ? 0
                      : (count / market.reviews.length * 100);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '$star',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: textSecondaryColor,
                            ),
                          ),
                        ),
                        Icon(Icons.star, size: 12, color: primaryColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: Colors.grey[800],
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              FractionallySizedBox(
                                widthFactor: percentage / 100,
                                child: Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$count',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 16),

                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reviewsWithUser.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildReviewItem(reviewsWithUser[index]);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMarketStatsImproved() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItemImproved(
            icon: Iconsax.box,
            title: tr('products'),
            value: products.length.toString(),
          ),
          Container(
            height: 40,
            width: 1,
            color: textSecondaryColor.withOpacity(0.3),
          ),
          _buildStatItemImproved(
            icon: Iconsax.star,
            title: tr('rating'),
            value: market.getAverageRating().toStringAsFixed(1),
          ),
          Container(
            height: 40,
            width: 1,
            color: textSecondaryColor.withOpacity(0.3),
          ),
          _buildStatItemImproved(
            icon: Iconsax.message_text,
            title: tr('review'),
            value: market.getNumberOfComments().toString(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItemImproved({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 24, color: primaryColor),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 12),
        ),
      ],
    );
  }

  SliverAppBar _buildMarketHeader() {
    return SliverAppBar(
      expandedHeight: 250.0,
      floating: false,
      pinned: true,
      // backgroundColor: darkColor,
      foregroundColor: textPrimaryColor,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new),
        onPressed: () => Get.back(),
      ),
      actions: [
        if (!widget.isBlocked)
          IconButton(
            icon: const Icon(Iconsax.share),
            onPressed: () => _shareMarket(market.id),
          ),
        IconButton(
          icon: Icon(
            isInFavorite ? Iconsax.heart5 : Iconsax.heart,
            color: isInFavorite ? Colors.red : textPrimaryColor,
          ),
          onPressed: () async {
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

            await HapticFeedback.lightImpact();

            final db = DatabaseService(widget.userData!.uid);
            setState(() => isInFavorite = !isInFavorite);

            try {
              if (isInFavorite) {
                await db.addMarketInFavorite(market.id);
              } else {
                await db.removeMarketInFavorite(market.id);
              }
            } catch (e) {
              setState(() => isInFavorite = !isInFavorite);

              NotificationExtension.showGetXNotification(
                message: tr('error_occurred'),
                type: NotificationType.error,
              );
            }
          },
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          double top = constraints.biggest.height;
          double expandRatio = ((top - kToolbarHeight) / (250 - kToolbarHeight))
              .clamp(0.0, 1.0);
          return FlexibleSpaceBar(
            title: Opacity(
              opacity: 1.0 - expandRatio,
              child: Text(
                market.name,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
              ),
            ),
            centerTitle: true,
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (market.previewImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: market.previewImage,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: cardBackgroundColor,
                      child: Center(
                        child: CircularProgressIndicator(color: primaryColor),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: cardBackgroundColor,
                      child: const Icon(Icons.error, color: Colors.red),
                    ),
                  )
                else
                  Image.asset(
                    'assets/images/shop.png',
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xAA1E1E2F), Color(0x001E1E2F)],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: textPrimaryColor,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: market.logo.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: market.logo,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                        color: primaryColor,
                                      ),
                                    ),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                  )
                                : Icon(Icons.store, color: textPrimaryColor),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                market.name,
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimaryColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Iconsax.location,
                                    size: 16,
                                    color: textSecondaryColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      market.localization,
                                      style: GoogleFonts.poppins(
                                        color: textSecondaryColor,
                                        fontSize: 14,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF77CAF2,
                                  ).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF77CAF2),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  tr(market.category),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF77CAF2),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductCard(Announce announce) {
    Map<String, String> state = _states.firstWhere(
      (s) => s['value'] == announce.state,
    );
    return GestureDetector(
      onTap: () {
        Get.to(
          () => ProductScreen(
            allAnnounces: widget.allAnnounces,
            announce: announce,
            market: market,
            relatedProducts: products,
            userData: widget.userData,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xFF0C1E2C),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: CachedNetworkImage(
                imageUrl: announce.imageUrls[0],
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 120,
                  color: Colors.grey[700],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 120,
                  color: Colors.grey[800],
                  child: const Icon(Icons.error, color: Colors.red),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announce.title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimaryColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${NumberFormat('#,###').format(announce.price)} FCFA',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: textPrimaryColor, width: 1),
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: market.logo,
                            width: 16,
                            height: 16,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade300,
                              child: Icon(
                                Icons.store,
                                size: 10,
                                color: primaryColor,
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              child: Icon(
                                Icons.store,
                                size: 10,
                                color: primaryColor,
                              ),
                            ),
                            imageBuilder: (context, imageProvider) => Container(
                              decoration: BoxDecoration(
                                image: DecorationImage(
                                  image: imageProvider,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          market.name,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (announce.state == 'new' || announce.state == 'fresh')
                          ? Colors.green.withOpacity(0.2)
                          : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      tr(state['label'] as String),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color:
                            (announce.state == 'new' ||
                                announce.state == 'fresh')
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewItem(ReviewWithUser reviewWithUser) {
    final review = reviewWithUser.review;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withOpacity(0.2), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: primaryColor, width: 2),
                ),
                child: review.isAnonymous
                    ? Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey,
                        ),
                        child: Icon(
                          Icons.person,
                          color: textPrimaryColor,
                          size: 20,
                        ),
                      )
                    : ClipOval(
                        child: reviewWithUser.userImage.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: reviewWithUser.userImage,
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    Container(color: Colors.grey[300]),
                                errorWidget: (context, url, error) => Container(
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: Icon(
                                      Icons.person,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                color: Colors.grey[300],
                                child: const Center(
                                  child: Icon(Icons.person, color: Colors.grey),
                                ),
                              ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.isAnonymous
                          ? "Utilisateur anonyme"
                          : reviewWithUser.userName,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        RatingBarIndicator(
                          rating: review.rating,
                          itemBuilder: (context, _) =>
                              Icon(Icons.star, color: primaryColor, size: 14),
                          itemCount: 5,
                          itemSize: 14,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('dd MMM').format(review.createdAt),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            review.comment,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: textPrimaryColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
