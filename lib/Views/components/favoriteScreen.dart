import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/marketDetailScreen.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:url_launcher/url_launcher.dart';

class FavoriteScreen extends StatefulWidget {
  final List<Market> markets;
  final List<Announce> allAnnounces;
  final List<Announce> announces;
  final AppUserData? userData;
  final bool isDynamic;

  const FavoriteScreen({
    super.key,
    required this.userData,
    required this.markets,
    required this.allAnnounces,
    required this.announces,
    required this.isDynamic,
  });

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  late List<FavoriteMarket> favoriteMarkets;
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
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    favoriteMarkets = getFavoriteMarkets(
      widget.userData,
      widget.announces,
      widget.markets,
    );
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void didUpdateWidget(FavoriteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.announces != oldWidget.announces ||
        widget.markets != oldWidget.markets ||
        widget.userData != oldWidget.userData) {
      setState(() {
        favoriteMarkets = getFavoriteMarkets(
          widget.userData,
          widget.announces,
          widget.markets,
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FavoriteMarket> get filteredMarkets {
    if (_searchQuery.isEmpty) {
      return favoriteMarkets;
    }
    final query = _searchQuery.toLowerCase();
    return favoriteMarkets.where((fm) {
      final marketName = fm.market.name.toLowerCase();
      final marketCategory = fm.market.category.toLowerCase();

      final hasMatchingAnnounce = fm.announces.any(
        (a) =>
            a.title.toLowerCase().contains(query) ||
            a.description.toLowerCase().contains(query),
      );

      return marketName.contains(query) ||
          marketCategory.contains(query) ||
          hasMatchingAnnounce;
    }).toList();
  }

  void _launchPhoneCall(String phoneNumber) async {
    final url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      NotificationExtension.showGetXNotification(
        message: tr('call_failed'),
        type: NotificationType.error,
      );
    }
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr('my_favorites'),
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        body: Column(
          children: [
            _buildSearchBar(),
            const SizedBox(height: 10),

            if (favoriteMarkets.isEmpty)
              _buildEmptyFavoritesState()
            else if (filteredMarkets.isEmpty)
              _buildEmptySearchState()
            else
              _buildFavoritesList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: cardBackgroundColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: TextField(
          controller: _searchController,
          style: GoogleFonts.poppins(color: textPrimaryColor),
          decoration: InputDecoration(
            hintText: tr('search_hint_1'),
            hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
            prefixIcon: Icon(Icons.search, color: primaryColor),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: textSecondaryColor),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged();
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyFavoritesState() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 60, color: Colors.white70),
            SizedBox(height: 16),
            Text(
              tr('no_favorites_yet'),
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
            Text(
              tr('start_adding_favorites'),
              style: TextStyle(fontSize: 14, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearchState() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 60, color: Colors.white70),
            SizedBox(height: 16),
            Text(
              tr('no_favorite_found'),
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
            Text(
              tr('try_changing_search'),
              style: TextStyle(fontSize: 14, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesList() {
    return Expanded(
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredMarkets.length,
        itemBuilder: (context, marketIndex) {
          final favoriteMarket = filteredMarkets[marketIndex];
          return _buildMarketCard(favoriteMarket, context);
        },
      ),
    );
  }

  Widget _buildMarketCard(FavoriteMarket favoriteMarket, BuildContext context) {
    final relatedProducts = widget.announces.where((announce) {
      return announce.marketId == favoriteMarket.market.id;
    }).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  FocusScope.of(context).unfocus();
                  Get.to(
                    () => MarketDetailScreen(
                      market: favoriteMarket.market,
                      allMarkets: widget.markets,
                      products: relatedProducts,
                      allAnnounces: widget.allAnnounces,
                      userData: widget.userData,
                      index: 0,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: textPrimaryColor, width: 2),
                        ),
                        child: ClipOval(
                          child: favoriteMarket.market.logo.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: favoriteMarket.market.logo,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: primaryColor,
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.store),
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
                              favoriteMarket.market.name,
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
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
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    favoriteMarket.market.localization,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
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
                                color: primaryColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: primaryColor,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                tr(favoriteMarket.market.category),
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: primaryColor,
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _launchPhoneCall(favoriteMarket.market.phoneNumber),
                        icon: Icon(
                          Icons.phone,
                          size: 20,
                          color: textPrimaryColor,
                        ),
                        label: Text(
                          tr('call'),
                          style: GoogleFonts.poppins(
                            color: textPrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final phoneNumber = favoriteMarket.market.phoneNumber;
                          final whatsappUrl = Uri.parse(
                            'https://wa.me/$phoneNumber',
                          );
                          if (await canLaunchUrl(whatsappUrl)) {
                            await launchUrl(
                              whatsappUrl,
                              mode: LaunchMode.externalApplication,
                            );
                          } else {
                            NotificationExtension.showGetXNotification(
                              message: tr('whatsapp_error'),
                              type: NotificationType.warning,
                            );
                          }
                        },
                        icon: FaIcon(
                          FontAwesomeIcons.whatsapp,
                          size: 20,
                          color: primaryColor,
                        ),
                        label: Text(
                          tr('message'),
                          style: GoogleFonts.poppins(
                            color: textPrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: primaryColor, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (favoriteMarket.announces.isNotEmpty)
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final availableWidth = constraints.maxWidth;

                          // Définition du nombre de colonnes en fonction de la largeur
                          int columns = 2;
                          if (availableWidth >= 600 && availableWidth < 900) {
                            columns = 3;
                          } else if (availableWidth >= 900) {
                            columns = 3;
                          }

                          const spacing = 10.0;
                          final totalSpacing = (columns - 1) * spacing;
                          final itemWidth =
                              (availableWidth - totalSpacing) / columns;

                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: List.generate(
                              favoriteMarket.announces.length,
                              (index) {
                                final announce =
                                    favoriteMarket.announces[index];
                                return SizedBox(
                                  width: itemWidth,
                                  child: _buildAnnounceCard(announce),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                )
              else
                Center(
                  child: Text(
                    tr('no_announce_for_market'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),

              const SizedBox(height: 8),
            ],
          ),
          Positioned(
            top: 16,
            right: 16,
            child: GestureDetector(
              onTap: () async {
                final db = DatabaseService(widget.userData!.uid);
                await db.removeMarketInFavorite(favoriteMarket.market.id);
                for (var announce in favoriteMarket.announces) {
                  await db.removeAnnounceInFavorite(announce.id);
                }
                if (!widget.isDynamic) {
                  setState(() {
                    favoriteMarkets = favoriteMarkets.map((fm) {
                      if (fm.market.id == favoriteMarket.market.id) {
                        return FavoriteMarket(market: fm.market, announces: []);
                      }
                      return fm;
                    }).toList();
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.favorite, color: Colors.red, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnounceCard(Announce announce) {
    Map<String, String> state = _states.firstWhere(
      (s) => s['value'] == announce.state,
    );
    Market market = widget.markets.firstWhere(
      (m) => m.id == announce.marketId,
      orElse: () => Market(
        id: "",
        ownerId: "",
        name: "",
        description: "",
        localization: "",
        logo: "",
        previewImage: "",
        category: "",
        phoneNumber: "",
        status: "",
        statusInfos: "",
        views: 0,
        createdAt: DateTime.now(),
        reviews: [],
        seeStats: "expired",
        seeStatsDate: DateTime.now(),
      ),
    );
    final relatedProducts = widget.announces.where((a) {
      return a.marketId == announce.marketId;
    }).toList();
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        Get.to(
          () => ProductScreen(
            allAnnounces: widget.allAnnounces,
            announce: announce,
            market: market,
            relatedProducts: relatedProducts,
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
        child: Stack(
          children: [
            Column(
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
                  padding: const EdgeInsets.only(right: 12, left: 12, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        announce.title,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (announce.state == 'new' ||
                                  announce.state == 'fresh')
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
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () async {
                  final db = DatabaseService(widget.userData!.uid);
                  await db.removeAnnounceInFavorite(announce.id);
                  if (!widget.isDynamic) {
                    setState(() {
                      favoriteMarkets = favoriteMarkets.map((fm) {
                        return FavoriteMarket(
                          market: fm.market,
                          announces: fm.announces
                              .where((a) => a.id != announce.id)
                              .toList(),
                        );
                      }).toList();
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite, color: Colors.red, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<FavoriteMarket> getFavoriteMarkets(
  AppUserData? userData,
  List<Announce> announces,
  List<Market> markets,
) {
  if (userData == null) return [];

  final favoriteAnnounces = announces.where(
    (announce) => userData.favorite.announces.contains(announce.id),
  );

  final Map<String, List<Announce>> announcesByMarket = {};
  for (var announce in favoriteAnnounces) {
    announcesByMarket.putIfAbsent(announce.marketId, () => []);
    announcesByMarket[announce.marketId]!.add(announce);
  }

  final List<FavoriteMarket> favoriteMarkets = [];
  for (var marketId in announcesByMarket.keys) {
    final market = markets.firstWhere(
      (m) => m.id == marketId,
      orElse: () => throw Exception('Market not found: $marketId'),
    );
    favoriteMarkets.add(
      FavoriteMarket(market: market, announces: announcesByMarket[marketId]!),
    );
  }

  for (var marketId in userData.favorite.markets) {
    final alreadyInList = favoriteMarkets.any((f) => f.market.id == marketId);
    if (!alreadyInList) {
      final market = markets.firstWhere(
        (m) => m.id == marketId,
        orElse: () => throw Exception('Market not found: $marketId'),
      );
      favoriteMarkets.add(FavoriteMarket(market: market, announces: []));
    }
  }

  return favoriteMarkets;
}
