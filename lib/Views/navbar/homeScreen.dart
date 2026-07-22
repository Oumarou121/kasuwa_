import 'package:cached_network_image/cached_network_image.dart';
import 'package:diacritic/diacritic.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/category_data.dart';

class HomeScreen extends StatefulWidget {
  final AppUserData? userData;
  final Market? myMarket;
  final String role;
  final List<Announce> announces;
  final List<Announce> allAnnounces;
  final List<Market> markets;
  final List<Market> allMarkets;
  final String adminNumber;

  const HomeScreen({
    super.key,
    required this.myMarket,
    required this.userData,
    required this.role,
    required this.announces,
    required this.allAnnounces,
    required this.markets,
    required this.allMarkets,
    required this.adminNumber,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final PageController _featuredController = PageController(
    viewportFraction: 0.9,
  );
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  bool _showSearchResults = false;
  String? _selectedCategory;
  int _currentIndex = 0; // Pour la navigation bottom bar
  late TabController _tabController;

  final List<Map<String, String>> _states = [
    {'value': 'new', 'label': 'new_condition'},
    {'value': 'like_new', 'label': 'like_new_condition'},
    {'value': 'good', 'label': 'good_condition'},
    {'value': 'second_hand', 'label': 'second_hand_condition'},
    {'value': 'for_parts', 'label': 'for_parts_condition'},
    {'value': 'fresh', 'label': 'fresh_condition'},
    {'value': 'expired', 'label': 'expired_condition'},
  ];

  // Données pour la bottom navigation bar
  final List<Map<String, dynamic>> _bottomNavItems = [
    {'icon': Iconsax.home, 'label': 'Accueil'},
    {'icon': Iconsax.category, 'label': 'Catégories'},
    {'icon': Iconsax.message, 'label': 'Messagerie'},
    {'icon': Iconsax.shopping_cart, 'label': 'Panier'},
    {'icon': Iconsax.user, 'label': 'Mon Alibaba'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = categories.first['label'];
    _searchController.addListener(_onSearchChanged);
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _featuredController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    setState(() {
      _searchQuery = query;
      _showSearchResults = query.isNotEmpty;
    });
  }

  List<Announce> _getFilteredAnnounces() {
    return _selectedCategory == null || _selectedCategory == 'trending'
        ? widget.announces
        : widget.announces
              .where((announce) => announce.category == _selectedCategory)
              .toList();
  }

  List<Announce> _getFilteredAnnouncesQuery() {
    return _selectedCategory == null || _selectedCategory == 'trending'
        ? widget.allAnnounces
        : widget.allAnnounces
              .where((announce) => announce.category == _selectedCategory)
              .toList();
  }

  List<Market> _getFilteredMarkets() {
    return widget.markets;
    // _selectedCategory == null || _selectedCategory == 'trending'
    //     ? widget.markets
    //     :
    // widget.markets
    //     .where((market) => market.category == _selectedCategory)
    //     .toList();
  }

  List<Market> _getFilteredMarketsQuery() {
    return _selectedCategory == null || _selectedCategory == 'trending'
        ? widget.allMarkets
        : widget.allMarkets
              .where((market) => market.category == _selectedCategory)
              .toList();
  }

  List<Announce> _filterAnnouncements(String query) {
    final filteredAnnounces = _getFilteredAnnouncesQuery();
    if (query.isEmpty) return filteredAnnounces;

    final normalizedQuery = removeDiacritics(query.toLowerCase());
    return filteredAnnounces.where((announce) {
      final title = removeDiacritics(announce.title.toLowerCase());
      return title.contains(normalizedQuery);
    }).toList();
  }

  List<Market> _filterMarkets(String query) {
    final filteredMarkets = _getFilteredMarketsQuery();
    if (query.isEmpty) return filteredMarkets;

    final normalizedQuery = removeDiacritics(query.toLowerCase());
    return filteredMarkets.where((market) {
      final name = removeDiacritics(market.name.toLowerCase());
      return name.contains(normalizedQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    DateTime? lastPressed;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        final now = DateTime.now();
        if (lastPressed == null ||
            now.difference(lastPressed!) > const Duration(seconds: 2)) {
          lastPressed = now;
          NotificationExtension.showGetXNotification(
            message: tr('press_again_to_exit'),
            type: NotificationType.info,
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Stack(
            children: [
              NestedScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    // AppBar avec titre et tabs - MODIFIÉ avec nouvelle couleur
                    SliverAppBar(
                      backgroundColor: cardBackgroundColor,
                      elevation: 3,
                      shadowColor: Colors.black.withOpacity(0.3),
                      title: Text(
                        'Kasuwa',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      centerTitle: true,
                      pinned: true,
                      floating: true,
                      bottom: PreferredSize(
                        preferredSize: const Size.fromHeight(50),
                        child: Container(
                          color: cardBackgroundColor,
                          child: TabBar(
                            controller: _tabController,
                            indicatorColor: Colors.white,
                            indicatorWeight: 3,
                            indicatorSize: TabBarIndicatorSize.label,
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.white.withOpacity(0.7),
                            labelStyle: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            unselectedLabelStyle: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            tabs: const [
                              Tab(text: 'Produits'),
                              Tab(text: 'Fournisseurs'),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Barre de recherche
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _buildAlibabaSearchBar(),
                      ),
                    ),

                    // Catégories horizontales
                    // SliverToBoxAdapter(child: _buildCategoriesRow()),
                  ];
                },
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    // TAB 1: PRODUITS
                    _buildProductsTab(),

                    // TAB 2: FOURNISSEURS
                    _buildSuppliersTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // TAB 1: PRODUITS
  Widget _buildProductsTab() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Section "Sélections pour vous"
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          sliver: SliverToBoxAdapter(child: _buildSelectionsSection()),
        ),

        // Section "Inspirations"
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          sliver: SliverToBoxAdapter(child: _buildInspirationsSection()),
        ),

        // Produits en vedette
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: _buildFeaturedProductsGrid(),
        ),

        // Section "Meilleures offres"
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          sliver: SliverToBoxAdapter(child: _buildBestOffersSection()),
        ),

        // Produits similaires
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: _buildSimilarProductsGrid(),
        ),

        // Espace pour la bottom navigation bar
        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ],
    );
  }

  // TAB 2: FOURNISSEURS
  Widget _buildSuppliersTab() {
    final filteredMarkets = _getFilteredMarkets();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Section "Fournisseurs vérifiés"
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fournisseurs vérifiés',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Trouvez des fournisseurs fiables avec certification vérifiée',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Grille des fournisseurs
        if (filteredMarkets.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return _buildSupplierCard(filteredMarkets[index], index);
                },
                childCount: filteredMarkets.length > 10
                    ? 10
                    : filteredMarkets.length,
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(
                    Icons.store_mall_directory_outlined,
                    size: 60,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun fournisseur trouvé',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Section "Capacités des fournisseurs"
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          sliver: SliverToBoxAdapter(
            child: _buildSupplierCapabilitiesSection(),
          ),
        ),

        // Espace pour la bottom navigation bar
        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ],
    );
  }

  Widget _buildSupplierCard(Market market, int index) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo et image du fournisseur
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: CachedNetworkImage(
                  imageUrl: market.previewImage.isNotEmpty
                      ? market.previewImage
                      : 'https://via.placeholder.com/150',
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      Container(height: 100, color: Colors.grey[200]),
                  errorWidget: (context, url, error) => Container(
                    height: 100,
                    color: Colors.grey[200],
                    child: const Icon(
                      Icons.store,
                      size: 40,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    color: Colors.white,
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: market.logo.isNotEmpty
                          ? market.logo
                          : 'https://via.placeholder.com/40',
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          Container(color: Colors.grey[200]),
                      errorWidget: (context, url, error) => const Icon(
                        Icons.business,
                        size: 20,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Détails du fournisseur
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  market.name.length > 20
                      ? '${market.name.substring(0, 20)}...'
                      : market.name,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimaryColor,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Iconsax.location, size: 12, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        market.localization.length > 20
                            ? '${market.localization.substring(0, 20)}...'
                            : market.localization,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Iconsax.star, size: 12, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      market.getAverageRating().toStringAsFixed(1),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textPrimaryColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${market.getNumberOfComments()})',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cardBackgroundColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    market.category.isNotEmpty
                        ? tr(market.category)
                        : 'Général',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: cardBackgroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupplierCapabilitiesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey[50],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Capacités des fournisseurs',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCapabilityItem(Iconsax.clock, 'Réponse rapide'),
              _buildCapabilityItem(Iconsax.cpu, 'Capacités R&D'),
              _buildCapabilityItem(Iconsax.people, 'Les plus populaires'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCapabilityItem(IconData icon, String text) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cardBackgroundColor.withOpacity(0.1),
          ),
          child: Icon(icon, size: 24, color: cardBackgroundColor),
        ),
        const SizedBox(height: 8),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAlibabaSearchBar() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(color: Colors.black, fontSize: 14),
              decoration: InputDecoration(
                hintText: tr('search_hint'),
                hintStyle: GoogleFonts.poppins(color: Colors.grey[600]),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                prefixIcon: Icon(
                  Iconsax.search_normal,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ),
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Iconsax.scan_barcode, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sélections pour vous',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        // Section "Inspirations" à l'intérieur
        _buildInspirationsCard(),
      ],
    );
  }

  Widget _buildInspirationsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Inspirations',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Salle d\'exposition de réalité virtuelle',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Voir plus',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: cardBackgroundColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey[200],
                ),
                child: const Icon(Iconsax.video, size: 40, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInspirationsSection() {
    final filteredAnnounces = _getFilteredAnnounces();
    if (filteredAnnounces.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dernières offres',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: filteredAnnounces.take(5).length,
            itemBuilder: (context, index) {
              return _buildInspirationCard(filteredAnnounces[index], index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInspirationCard(Announce announce, int index) {
    final market = widget.allMarkets.firstWhereOrNull(
      (m) => m.id == announce.marketId,
    );

    return Container(
      width: 160,
      margin: EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image du produit
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: CachedNetworkImage(
              imageUrl: announce.imageUrls[0],
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(height: 100, color: Colors.grey[200]),
              errorWidget: (context, url, error) => Container(
                height: 100,
                color: Colors.grey[200],
                child: const Icon(Icons.error),
              ),
            ),
          ),

          // Détails du produit
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announce.title.length > 20
                      ? '${announce.title.substring(0, 20)}...'
                      : announce.title,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                Text(
                  '${announce.price} DT',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: cardBackgroundColor,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Iconsax.verify, size: 12, color: Colors.green),
                    const SizedBox(width: 4),
                    Text(
                      'Verified 1 yr',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  SliverGrid _buildFeaturedProductsGrid() {
    final filteredAnnounces = widget.allAnnounces;

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.75,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          return _buildAlibabaProductCard(filteredAnnounces[index], index);
        },
        childCount: filteredAnnounces.length > 10
            ? 10
            : filteredAnnounces.length,
      ),
    );
  }

  Widget _buildAlibabaProductCard(Announce announce, int index) {
    final market = widget.allMarkets.firstWhereOrNull(
      (m) => m.id == announce.marketId,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image du produit avec badge
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                child: CachedNetworkImage(
                  imageUrl: announce.imageUrls[0],
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      Container(height: 120, color: Colors.grey[200]),
                  errorWidget: (context, url, error) => Container(
                    height: 120,
                    color: Colors.grey[200],
                    child: const Icon(Icons.error),
                  ),
                ),
              ),
              if (index % 3 == 0)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '-10%',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Détails du produit
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announce.title.length > 25
                      ? '${announce.title.substring(0, 25)}...'
                      : announce.title,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                Text(
                  '${announce.price} FCFA',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cardBackgroundColor,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Iconsax.eye, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${(index + 1) * 100} vues',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                    const Spacer(),
                    const Icon(Iconsax.verify, size: 12, color: Colors.green),
                    const SizedBox(width: 2),
                    Text(
                      'Verified',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cardBackgroundColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Iconsax.truck, size: 12, color: cardBackgroundColor),
                      const SizedBox(width: 4),
                      Text(
                        'Livraison GRATUITE',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: cardBackgroundColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBestOffersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meilleures offres',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: cardBackgroundColor.withOpacity(0.05),
          ),
          child: Row(
            children: [
              Icon(
                Iconsax.ticket_discount,
                size: 32,
                color: cardBackgroundColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trouvez les meilleurs prix sur notre plateforme',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Prix inférieur à celui des produits similaires',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  SliverGrid _buildSimilarProductsGrid() {
    final filteredAnnounces = _getFilteredAnnounces();
    // Prendre les 4 derniers produits pour la section "similaires"
    final similarProducts = filteredAnnounces.length > 4
        ? filteredAnnounces.sublist(0, 4)
        : filteredAnnounces;

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        return _buildSimilarProductCard(similarProducts[index], index);
      }, childCount: similarProducts.length),
    );
  }

  Widget _buildSimilarProductCard(Announce announce, int index) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            child: CachedNetworkImage(
              imageUrl: announce.imageUrls[0],
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(height: 100, color: Colors.grey[200]),
            ),
          ),

          // Détails
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announce.title.length > 20
                      ? '${announce.title.substring(0, 20)}...'
                      : announce.title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${announce.price} DT',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (index % 2 == 0)
                      Text(
                        '${(announce.price * 1.2).toInt()} DT',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.grey[500],
                          decoration: TextDecoration.lineThrough,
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
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'MOQ: ${index + 1}',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
