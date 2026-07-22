import 'package:diacritic/diacritic.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/review.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/Auth/registerScreen.dart';
import 'package:kasuwa/Views/components/SellerStatsPage.dart';
import 'package:kasuwa/Views/components/addAnnounceScreen.dart';
import 'package:kasuwa/Views/components/editAnnounceScreen.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:kasuwa/Views/components/utils.dart';
import 'package:kasuwa/Views/profile/updateMarket.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:share_plus/share_plus.dart';

class AdminMarketScreen extends StatefulWidget {
  final Market? market;
  final List<Announce> announces;
  final List<Announce> allAnnounces;
  final AppUserData userData;

  const AdminMarketScreen({
    super.key,
    required this.market,
    required this.announces,
    required this.allAnnounces,
    required this.userData,
  });

  @override
  State<AdminMarketScreen> createState() => _AdminMarketScreenState();
}

class _AdminMarketScreenState extends State<AdminMarketScreen> {
  String searchQuery = '';
  String sortCriteria = 'recent';
  int currentPage = 1;
  final int announcesPerPage = 24;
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

  final AdminService adminService = AdminService();
  final AnnounceService announceService = AnnounceService();
  final NotificationService _notify = NotificationService();

  Market? market;
  List<Announce> announces = [];
  AppUserData? userData;

  late List<ReviewWithUser> reviewsWithUser;
  bool _isLoadingReviews = false;

  @override
  void initState() {
    super.initState();
    setState(() {
      userData = widget.userData;
      market = widget.market;
      announces = widget.announces;
    });
    _loadReviews();
  }

  @override
  void didUpdateWidget(AdminMarketScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (userData! != oldWidget.userData ||
        widget.announces != oldWidget.announces ||
        widget.market != oldWidget.market) {
      setState(() {
        userData = userData!;
        market = widget.market;
        announces = widget.announces;
      });
    }
  }

  Future<void> _loadReviews() async {
    if (userData!.marketId.isNotEmpty && market != null) {
      setState(() => _isLoadingReviews = true);
      try {
        reviewsWithUser = await getReviewWithUserInfo(market!.reviews);
      } catch (e) {
        debugPrint('Error loading reviews: $e');
        reviewsWithUser = [];
      } finally {
        if (mounted) {
          setState(() => _isLoadingReviews = false);
        }
      }
    }
  }

  List<Announce> _getFullFilteredAnnounces() {
    final normalizedQuery = removeDiacritics(searchQuery.toLowerCase());

    List<Announce> filtered = announces.where((announce) {
      if (normalizedQuery.isEmpty) return true;

      final title = removeDiacritics(announce.title.toLowerCase());
      final description = removeDiacritics(announce.description.toLowerCase());

      return title.contains(normalizedQuery) ||
          description.contains(normalizedQuery);
    }).toList();

    switch (sortCriteria) {
      case 'recent':
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'price_high':
        filtered.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'price_low':
        filtered.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'state':
        filtered.sort((a, b) => a.state.compareTo(b.state));
        break;
    }

    return filtered;
  }

  List<Announce> getFilteredAnnounces() {
    final fullList = _getFullFilteredAnnounces();
    final startIndex = (currentPage - 1) * announcesPerPage;
    final endIndex = startIndex + announcesPerPage;
    return endIndex > fullList.length
        ? fullList.sublist(startIndex)
        : fullList.sublist(startIndex, endIndex);
  }

  void _shareMarket(String marketId) {
    const baseUrl = 'https://marche-express-ne.web.app';
    final url = '$baseUrl/market/$marketId';

    Share.share(
      'Découvrez la boutique ${market!.name} sur Marché Express : $url',
      subject: 'Boutique Marché Express',
    );
  }

  void _shareAnnounce(Announce announce) {
    const baseUrl = 'https://marche-express-ne.web.app';
    final url = '$baseUrl/announce/${announce.id}';

    Share.share(
      'Découvrez ${announce.title} sur Marché Express : $url',
      subject: 'Annonce Marché Express',
    );
  }

  void _showAllReviews() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 80,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      tr('my_market_statistics'),
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Text(
                    market!.getAverageRating().toStringAsFixed(1),
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  RatingBarIndicator(
                    rating: market!.getAverageRating(),
                    itemBuilder: (context, _) =>
                        Icon(Icons.star, color: primaryColor, size: 16),
                    itemCount: 5,
                    itemSize: 16,
                  ),
                  const SizedBox(height: 16),

                  ...[5, 4, 3, 2, 1].map((star) {
                    int count = market!.reviews
                        .where((r) => r.rating == star)
                        .length;
                    double percentage = market!.reviews.isEmpty
                        ? 0
                        : (count / market!.reviews.length * 100);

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

                  if (_isLoadingReviews)
                    Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    )
                  else if (reviewsWithUser.isEmpty)
                    Center(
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
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr('be_first_to_review'),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: reviewsWithUser.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        return _buildReviewItem(
                          reviewsWithUser[index],
                          context,
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoMarketState() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.store, size: 50, color: primaryColor),
          const SizedBox(height: 16),
          Text(
            tr('no_market'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16, color: textSecondaryColor),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              Get.to(() => RegisterScreen(userData: userData!));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              tr('create_market'),
              style: GoogleFonts.poppins(color: textPrimaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoAnnouncesState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.inventory_2, size: 50, color: textSecondaryColor),
          const SizedBox(height: 16),
          Text(
            tr('no_announcements_in_market'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16, color: textSecondaryColor),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _addNewAnnounce,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              tr('add_first_announce'),
              style: GoogleFonts.poppins(color: textPrimaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultsState(String searchQuery) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 50, color: textSecondaryColor),
          const SizedBox(height: 16),
          Text(
            '${tr('no_results')} "$searchQuery"',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16, color: textSecondaryColor),
          ),
          const SizedBox(height: 16),
          Text(
            tr('try_different_search'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 14, color: textSecondaryColor),
          ),
        ],
      ),
    );
  }

  void _toggleMarketActions() {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dialogWidth),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('choose_action'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 20),

                _buildContactOption(
                  icon: Icons.edit,
                  label: tr('edit_market'),
                  color: Colors.green,
                  onTap: () async {
                    Navigator.pop(context);
                    FocusScope.of(context).unfocus();
                    final updatedMarket = await Get.to(
                      () => UpdateMarketScreen(
                        market: market!,
                        userData: userData!,
                      ),
                    );
                    if (updatedMarket != null) {
                      setState(() {
                        market = updatedMarket;
                      });
                    }
                  },
                ),

                if (market!.seeStats == 'pending' ||
                    market!.seeStats == 'expired') ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.check_circle,
                    label: tr('allowed_see_stats_request'),
                    color: Colors.green,
                    onTap: () async {
                      Navigator.pop(ctx);
                      FocusScope.of(context).unfocus();
                      showDialogConfirm(
                        isAlert: false,
                        context: context,
                        msg: tr('allowed_see_stats_request'),
                        action1: () async {
                          await MarketService().updateMultipleFields(
                            widget.market!.id,
                            {
                              'seeStats': 'allowed',
                              'seeStatsDate': DateTime.now().toIso8601String(),
                            },
                          );
                        },
                        action2: () {
                          _notify.sendNotification(
                            type: "user",
                            tokens: [userData!.fcmToken],
                            title: "Demande acceptée",
                            message:
                                "Votre demande de consultation des statistiques a été acceptée.",
                          );
                        },
                        contextParent: null,
                      );
                    },
                  ),

                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.block,
                    label: tr('denied_see_stats_request'),
                    color: Colors.red,
                    onTap: () async {
                      Navigator.pop(ctx);
                      FocusScope.of(context).unfocus();
                      showDialogConfirm(
                        isAlert: true,
                        context: context,
                        msg: tr('denied_see_stats_request'),
                        action1: () async {
                          await MarketService().updateDataOfValueInMarket(
                            widget.userData.uid,
                            widget.market!.id,
                            'seeStats',
                            'denied',
                          );
                        },
                        action2: () {
                          _notify.sendNotification(
                            type: "user",
                            tokens: [userData!.fcmToken],
                            title: "Demande refusée",
                            message:
                                "Votre demande de consultation des statistiques a été refusée.",
                          );
                        },
                        contextParent: null,
                      );
                    },
                  ),
                ],

                if (market!.seeStats == 'allowed') ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.exposure_minus_1_rounded,
                    label: tr('expired_see_stats_request'),
                    color: Colors.red,
                    onTap: () async {
                      Navigator.pop(ctx);
                      FocusScope.of(context).unfocus();
                      showDialogConfirm(
                        isAlert: false,
                        context: context,
                        msg: tr('expired_see_stats_request'),
                        action1: () async {
                          await MarketService().updateDataOfValueInMarket(
                            widget.userData.uid,
                            widget.market!.id,
                            'seeStats',
                            'expired',
                          );
                        },
                        action2: () {
                          _notify.sendNotification(
                            type: "user",
                            tokens: [userData!.fcmToken],
                            title: "Accès aux stats expiré",
                            message: "Votre accès aux statistiques a expiré.",
                          );
                        },
                        contextParent: null,
                      );
                    },
                  ),
                ],

                const SizedBox(height: 8),
                _buildContactOption(
                  icon: Iconsax.eye,
                  label: tr('view_stats'),
                  color: Colors.blue,
                  onTap: () async {
                    Navigator.pop(ctx);
                    FocusScope.of(context).unfocus();
                    Get.to(
                      () => SellerStatsPage(
                        market: widget.market!,
                        allAnnounces: widget.allAnnounces,
                        relatedProducts: widget.announces,
                        userData: widget.userData,
                      ),
                    );
                  },
                ),

                if (market!.status != "valid") ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.check_circle,
                    label: tr('valid_market'),
                    color: Colors.green,
                    onTap: () {
                      Navigator.pop(context);
                      showDialogConfirm(
                        isAlert: false,
                        context: context,
                        msg: tr('valid_this_market'),
                        action1: () async {
                          await adminService.approveMarket(userData!);
                          setState(() {
                            market = market!.copyWith(status: 'valid');

                            announces = announces
                                .map(
                                  (a) => a.copyWith(
                                    status: 'valid',
                                    statusInfos: "",
                                  ),
                                )
                                .toList();
                          });
                        },
                        action2: () {},
                        contextParent: null,
                      );
                    },
                  ),
                ],

                if (market!.status != "blocked") ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.pause_circle_filled_rounded,
                    label: tr('blocked_this_market'),
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      _showRejectionDialog(
                        userData!,
                        null,
                        action: () {
                          setState(() {});
                        },
                      );
                    },
                  ),
                ],

                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    foregroundColor: textSecondaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    tr('cancel'),
                    style: GoogleFonts.poppins(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showRejectionDialog(
    AppUserData user,
    Announce? announce, {
    required VoidCallback action,
  }) {
    final List<String> predefinedReasons = [
      'Informations incomplètes',
      'Documents non valides',
      'Non-respect des conditions',
      'Profil suspect',
      'Autre raison',
    ];

    String? selectedReason = 'Informations incomplètes';
    String customReason = '';
    bool showCustomInput = false;
    final TextEditingController customReasonController =
        TextEditingController();
    final formKey = GlobalKey<FormState>();
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Color(0xFF0C1E2C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: dialogWidth,
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('rejection_reason'),
                          style: TextStyle(
                            color: textPrimaryColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          tr('select_reason'),
                          style: TextStyle(
                            color: Colors.grey[400]!,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: darkColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: primaryColor.withOpacity(0.3),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              dropdownColor: darkColor,
                              value: selectedReason,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: primaryColor,
                              ),
                              hint: Text(
                                'custom_reason',
                                style: TextStyle(color: Colors.grey[400]!),
                              ),
                              items: predefinedReasons.map((String reason) {
                                return DropdownMenuItem<String>(
                                  value: reason,
                                  child: Text(
                                    reason,
                                    style: TextStyle(color: textPrimaryColor),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() {
                                  selectedReason = newValue;
                                  showCustomInput = newValue == 'Autre raison';
                                  if (!showCustomInput) {
                                    customReasonController.clear();
                                  }
                                });
                              },
                            ),
                          ),
                        ),

                        if (showCustomInput) ...[
                          const SizedBox(height: 20),
                          Text(
                            tr('custom_reason'),
                            style: TextStyle(
                              color: Colors.grey[400]!,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: customReasonController,
                            maxLines: 3,
                            style: TextStyle(color: textPrimaryColor),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: darkColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              hintText: tr('rejection_reason'),
                              hintStyle: TextStyle(color: Colors.grey[400]!),
                            ),
                            validator: (value) {
                              if (showCustomInput &&
                                  (value == null || value.isEmpty)) {
                                return tr('custom_reason');
                              }
                              return null;
                            },
                            onChanged: (value) => customReason = value,
                          ),
                        ],

                        const SizedBox(height: 30),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                tr('cancel'),
                                style: TextStyle(color: Colors.grey[400]!),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFFD63031),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                if (formKey.currentState!.validate()) {
                                  final rejectionReason = showCustomInput
                                      ? customReason
                                      : selectedReason ?? '';

                                  showDialogConfirm(
                                    isAlert: true,
                                    context: context,
                                    msg: announce != null
                                        ? "${tr('confirm_blocked_this')} ${announce.title}"
                                        : tr('blocked_this_market'),

                                    action1: () async {
                                      if (announce == null) {
                                        await adminService.rejectMarket(
                                          userData!,
                                          rejectionReason,
                                        );
                                        setState(() {
                                          market = market!.copyWith(
                                            status: 'blocked',
                                            statusInfos: rejectionReason,
                                          );

                                          announces = announces
                                              .map(
                                                (a) => a.copyWith(
                                                  status: 'blocked',
                                                  statusInfos: rejectionReason,
                                                ),
                                              )
                                              .toList();
                                          action();
                                        });
                                      } else {
                                        await announceService
                                            .updateAnnounceStatus(
                                              announce.id,
                                              'blocked',
                                              rejectionReason,
                                            );
                                        setState(() {
                                          final index = announces.indexWhere(
                                            (a) => a.id == announce.id,
                                          );
                                          if (index != -1) {
                                            announces[index] = announce
                                                .copyWith(
                                                  status: 'blocked',
                                                  statusInfos: rejectionReason,
                                                );
                                            action();
                                          }
                                        });
                                      }
                                    },
                                    action2: () {
                                      Navigator.pop(context);
                                    },
                                    contextParent: null,
                                  );
                                }
                              },
                              child: Text(
                                tr('confirm_rejection'),
                                style: TextStyle(color: textPrimaryColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Widget _buildActionItem({
  //   required IconData icon,
  //   required String label,
  //   required Color color,
  //   required VoidCallback onTap,
  // }) {
  //   return SizedBox(
  //     child: GestureDetector(
  //       onTap: onTap,
  //       child: _ModernActionItem(icon: icon, label: label, color: color),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              title: Text(
                tr('your_market'),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
              ),
              leading: IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.of(context).pop([announces, market, userData]);
                },
              ),
              iconTheme: IconThemeData(color: textPrimaryColor),
              backgroundColor: darkColor,
              actions: [
                if (market != null)
                  IconButton(
                    icon: Icon(Icons.more_vert, color: primaryColor),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      _toggleMarketActions();
                    },
                  ),
              ],
            ),
            backgroundColor: darkColor,
            body: market != null
                ? RefreshIndicator(
                    onRefresh: () async {
                      await Future.delayed(const Duration(seconds: 1));
                      setState(() {});
                      _loadReviews();
                    },
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        100.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMarketInfoCard(),
                          const SizedBox(height: 20),
                          _buildMarketStatsCard(),
                          const SizedBox(height: 20),
                          _buildMyAnnouncesSection(),
                        ],
                      ),
                    ),
                  )
                : Center(
                    child: SizedBox(height: 300, child: _buildNoMarketState()),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: market!.previewImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: market!.previewImage,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          height: 150,
                          color: Colors.grey[700],
                          child: Center(
                            child: CircularProgressIndicator(
                              color: primaryColor,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          height: 150,
                          color: Colors.grey[800],
                          child: Icon(Icons.error, color: Colors.red),
                        ),
                      )
                    : Image.asset(
                        'assets/images/shop.png',
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
              ),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  // gradient: LinearGradient(
                  //   begin: Alignment.bottomCenter,
                  //   end: Alignment.topCenter,
                  //   colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                  // ),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: textPrimaryColor, width: 2),
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: market!.logo,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey.shade300,
                        child: Icon(Icons.store, size: 30, color: primaryColor),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Icon(Icons.store, size: 30, color: primaryColor),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.9),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.share,
                          color: textPrimaryColor,
                          size: 20,
                        ),
                        onPressed: () {
                          _shareMarket(market!.id);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildMarketDetails(),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          market!.name,
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: textPrimaryColor,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Iconsax.star, size: 18, color: Colors.amber),
            const SizedBox(width: 4),
            Text(
              market!.getAverageRating().toStringAsFixed(1),
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textPrimaryColor,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '(${market!.getNumberOfComments()} ${tr('reviews')})',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: textSecondaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.location_on, size: 18, color: textSecondaryColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                market!.localization,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: textSecondaryColor,
                ),
              ),
            ),
          ],
        ),
        if (market!.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            market!.description,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: textSecondaryColor,
              height: 1.5,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          '${tr('member_since')} ${DateFormat('MMM yyyy').format(market!.createdAt)}',
          style: GoogleFonts.poppins(fontSize: 12, color: textSecondaryColor),
        ),
      ],
    );
  }

  Widget _buildMarketStatsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(20),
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
          Text(
            tr('statistics'),
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                icon: Iconsax.box,
                title: tr('announcements_tab'),
                value: announces.length.toString(),
              ),
              Container(
                height: 40,
                width: 1,
                color: textSecondaryColor.withOpacity(0.3),
              ),
              _buildStatItem(
                icon: Iconsax.star,
                title: tr('rating'),
                value: market!.getAverageRating().toStringAsFixed(1),
                isReviews: true,
              ),
              Container(
                height: 40,
                width: 1,
                color: textSecondaryColor.withOpacity(0.3),
              ),
              _buildStatItem(
                icon: Iconsax.message,
                title: tr('reviews'),
                value: market!.getNumberOfComments().toString(),
                isReviews: true,
              ),
              // _buildStatItem(
              //   icon: Iconsax.eye,
              //   title: tr('nbr_views'),
              //   value: widget.market!.views.toString(),
              // ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String title,
    required String value,
    bool isReviews = false,
  }) {
    final content = Column(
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

    return isReviews
        ? InkWell(
            onTap: _showAllReviews,
            borderRadius: BorderRadius.circular(8),
            splashColor: primaryColor.withOpacity(0.3),
            child: content,
          )
        : content;
  }

  Widget _buildMyAnnouncesSection() {
    final fullFilteredAnnounces = _getFullFilteredAnnounces();
    final filteredAnnounces = getFilteredAnnounces();
    final totalPages = (fullFilteredAnnounces.length / announcesPerPage).ceil();
    // final AdBannerManager bannerManager = AdBannerManager(widget.banners);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${tr('your_announcements')} (${fullFilteredAnnounces.length})',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textPrimaryColor,
              ),
            ),
            TextButton.icon(
              icon: Icon(Icons.add, color: primaryColor, size: 20),
              label: Text(
                tr('add'),
                style: GoogleFonts.poppins(color: primaryColor),
              ),
              onPressed: () {
                _addNewAnnounce();
              },
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                decoration: InputDecoration(
                  hintText: tr('search_hint_1'),
                  prefixIcon: Icon(Icons.search, color: textSecondaryColor),
                  filled: true,
                  fillColor: cardBackgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                    currentPage = 1;
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 1,
              child: PopupMenuButton<String>(
                onSelected: (value) {
                  setState(() {
                    sortCriteria = value;
                    currentPage = 1;
                  });
                },
                itemBuilder: (context) => [
                  _popupMenuItem('recent', tr('recent')),
                  _popupMenuItem('oldest', tr('oldest')),
                  _popupMenuItem('price_high', tr('price_high')),
                  _popupMenuItem('price_low', tr('price_low')),
                  _popupMenuItem('state', tr('state')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.sort, size: 20, color: textSecondaryColor),
                        const SizedBox(width: 6),
                        Text(
                          tr('sort'),
                          style: GoogleFonts.poppins(color: textSecondaryColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        if (market!.status == "blocked") ...[
          Center(
            child: Column(
              children: [
                Text(
                  tr('market_blocked'),
                  style: GoogleFonts.poppins(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  market!.statusInfos,
                  style: GoogleFonts.poppins(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ] else if (market!.status == "pending") ...[
          Center(
            child: Column(
              children: [
                Text(
                  tr('market_pending'),
                  style: GoogleFonts.poppins(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  market!.statusInfos,
                  style: GoogleFonts.poppins(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        if (fullFilteredAnnounces.isEmpty)
          if (searchQuery.isEmpty)
            _buildNoAnnouncesState()
          else
            _buildNoSearchResultsState(searchQuery)
        else
          Column(
            children: [
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 1,
                itemBuilder: (context, _) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableWidth = constraints.maxWidth;

                        int columns = 2;
                        if (availableWidth >= 600 && availableWidth < 900) {
                          columns = 3;
                        } else if (availableWidth >= 900) {
                          columns = 4;
                        }

                        const spacing = 16.0;
                        final totalSpacing = (columns - 1) * spacing;
                        final itemWidth =
                            (availableWidth - totalSpacing) / columns;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: List.generate(filteredAnnounces.length, (
                            index,
                          ) {
                            return SizedBox(
                              width: itemWidth,
                              child: _buildAnnounceCard(
                                filteredAnnounces[index],
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  );
                },
              ),

              // Pagination
              _buildPaginationControls(
                fullFilteredAnnounces.length,
                totalPages,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildPaginationControls(int totalItems, int totalPages) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: currentPage > 1 ? primaryColor : Colors.grey,
            ),
            onPressed: currentPage > 1
                ? () => setState(() => currentPage--)
                : null,
          ),
          const SizedBox(width: 16),
          Text(
            '${tr('page')} $currentPage/$totalPages',
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: Icon(
              Icons.arrow_forward,
              color: currentPage < totalPages ? primaryColor : Colors.grey,
            ),
            onPressed: currentPage < totalPages
                ? () => setState(() => currentPage++)
                : null,
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _popupMenuItem(String value, String label) {
    return PopupMenuItem(
      value: value,
      child: Text(label, style: GoogleFonts.poppins(color: textPrimaryColor)),
    );
  }

  Widget _buildAnnounceCard(Announce announce) {
    Map<String, String> state = _states.firstWhere(
      (s) => s['value'] == announce.state,
      orElse: () => _states[0],
    );

    bool isBlocked = (announce.status == "blocked");
    bool isPending = (announce.status == "pending");

    return GestureDetector(
      onTap: () {
        // Navigation possible ici si besoin
      },
      child: Container(
        decoration: BoxDecoration(
          color: cardBackgroundColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: isBlocked
                          ? ColorFiltered(
                              colorFilter: const ColorFilter.matrix([
                                0.2126,
                                0.7152,
                                0.0722,
                                0,
                                0,
                                0.2126,
                                0.7152,
                                0.0722,
                                0,
                                0,
                                0.2126,
                                0.7152,
                                0.0722,
                                0,
                                0,
                                0,
                                0,
                                0,
                                1,
                                0,
                              ]),
                              child: CachedNetworkImage(
                                imageUrl: announce.imageUrls.first,
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  height: 120,
                                  color: Colors.grey[700],
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  height: 120,
                                  color: Colors.grey[800],
                                  child: const Icon(
                                    Icons.error,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: announce.imageUrls.first,
                              height: 120,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                height: 120,
                                color: Colors.grey[700],
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                height: 120,
                                color: Colors.grey[800],
                                child: const Icon(
                                  Icons.error,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                    ),

                    if (isBlocked || isPending)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isBlocked ? Colors.red : Colors.orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isBlocked ? tr('block') : tr('in_checking'),
                            style: GoogleFonts.poppins(
                              color: textPrimaryColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(11.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        announce.title,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isBlocked
                              ? Colors.grey[400]
                              : textPrimaryColor,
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
                          color: isBlocked ? Colors.grey[500] : primaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isBlocked
                                  ? Colors.grey[700]
                                  : (announce.state == 'new' ||
                                        announce.state == 'fresh')
                                  ? Colors.green.withOpacity(0.2)
                                  : Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tr(state['label'] as String),
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: isBlocked
                                    ? Colors.grey[400]
                                    : (announce.state == 'new' ||
                                          announce.state == 'fresh')
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Bouton d’options
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () {
                  debugPrint('showEditDialog called for ${announce.id}');
                  showEditDialog(announce);
                },
                icon: Icon(Icons.more_vert, size: 20, color: textPrimaryColor),
                style: IconButton.styleFrom(
                  backgroundColor: darkColor.withOpacity(0.8),
                  padding: const EdgeInsets.all(6),
                ),
              ),
            ),

            // Overlay visible, mais sans bloquer les clics
            if (isBlocked)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          announce.statusInfos,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: textPrimaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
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

  void _addNewAnnounce() async {
    String status = userData!.userSettings.status;
    FocusScope.of(context).unfocus();
    final newAnnounce = await Get.to(
      () => AddAnnounceScreen(
        ownerId: userData!.uid,
        marketId: market!.id,
        status: (status == 'check')
            ? "valid"
            : (status == 'rejected')
            ? "blocked"
            : 'pending',
        statusInfos: (status == 'check')
            ? ""
            : (status == 'rejected')
            ? userData!.userSettings.reason
            : "En attente de validation",
      ),
    );
    if (newAnnounce != null) {
      setState(() {
        announces.add(newAnnounce);
      });
    }
  }

  void _editAnnounce(Announce announce) async {
    FocusScope.of(context).unfocus();
    final updatedAnnounce = await Get.to(
      () => EditAnnounceScreen(announce: announce),
    );
    if (updatedAnnounce != null) {
      setState(() {
        final index = announces.indexWhere((a) => a.id == updatedAnnounce.id);
        if (index != -1) announces[index] = updatedAnnounce;
      });
    }
  }

  void showEditDialog(Announce announce) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dialogWidth),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  announce.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 20),

                _buildContactOption(
                  icon: Iconsax.eye,
                  color: Colors.teal,
                  label: tr('preview'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Get.to(
                      () => ProductScreen(
                        allAnnounces: widget.allAnnounces,
                        announce: announce,
                        market: market!,
                        relatedProducts: widget.announces
                            .where((a) => a.status == 'valid')
                            .toList(),
                        userData: userData!,
                        isBlocked:
                            announce.status != "valid" ||
                            market!.status != 'valid',
                        isMarketBlocked: market!.status == 'blocked',
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),

                _buildContactOption(
                  icon: Icons.edit,
                  color: Colors.blue,
                  label: tr('edit'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editAnnounce(announce);
                  },
                ),
                if (announce.state == 'valid') ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Iconsax.share,
                    color: Colors.green,
                    label: tr('share'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _shareAnnounce(announce);
                    },
                  ),
                ],

                if (announce.status != "valid") ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.check_circle,
                    label: tr('valid_this_announce'),
                    color: Colors.green,
                    onTap: () {
                      Navigator.pop(context);
                      showDialogConfirm(
                        isAlert: false,
                        context: context,
                        msg: "${tr('confirm_valid_this')} ${announce.title}",
                        action1: () async {
                          await announceService.updateAnnounceStatus(
                            announce.id,
                            'valid',
                            '',
                          );
                          setState(() {
                            final index = announces.indexWhere(
                              (a) => a.id == announce.id,
                            );
                            if (index != -1) {
                              announces[index] = announce.copyWith(
                                status: 'valid',
                                statusInfos: '',
                              );
                            }
                          });
                        },
                        action2: () {},
                        contextParent: null,
                      );
                    },
                  ),
                ],

                if (announce.status != "blocked") ...[
                  const SizedBox(height: 8),
                  _buildContactOption(
                    icon: Icons.pause_circle_filled_rounded,
                    label: tr('blocked_this_announce'),
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      _showRejectionDialog(
                        userData!,
                        announce,
                        action: () {
                          setState(() {});
                        },
                      );
                    },
                  ),
                ],

                const SizedBox(height: 8),
                _buildContactOption(
                  icon: Icons.delete,
                  color: Colors.red,
                  label: tr('delete'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showDialogConfirm(
                      isAlert: true,
                      context: context,
                      msg:
                          "${tr('delete_announcement_confirm')} ${announce.title} ?",
                      action1: () async {
                        await AnnounceService().deleteAnnounce(announce);
                        setState(() {
                          announces.removeWhere((a) => a.id == announce.id);
                        });
                      },
                      action2: () {},
                      contextParent: null,
                    );
                  },
                ),

                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    foregroundColor: textSecondaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    tr('cancel'),
                    style: GoogleFonts.poppins(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactOption({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      borderRadius: BorderRadius.circular(14),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: textPrimaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: textSecondaryColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewItem(ReviewWithUser reviewWithUser, BuildContext context) {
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
              IconButton(
                icon: Icon(Iconsax.trash, color: Colors.red),
                onPressed: () {
                  showDialogConfirm(
                    isAlert: true,
                    context: context,
                    msg: tr('confirm_delete_review'),
                    action1: () async {
                      await MarketService().deleteReview(market!.id, review);
                      setState(() {
                        market = market!.copyWith(
                          reviews: market!.reviews
                              .where((r) => r != review)
                              .toList(),
                        );
                      });
                      await _loadReviews();
                    },
                    action2: () {
                      Navigator.pop(context);
                    },
                    contextParent: null,
                  );
                },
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
