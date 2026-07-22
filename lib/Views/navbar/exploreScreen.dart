import 'package:diacritic/diacritic.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:kasuwa/Views/components/marketDetailScreen.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kasuwa/config/appTheme.dart';

class ExploreScreen extends StatefulWidget {
  final List<Announce> announces;
  final List<Market> markets;
  final AppUserData? userData;

  const ExploreScreen({
    super.key,
    required this.announces,
    required this.markets,
    required this.userData,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  int _currentPage = 1;
  static const int _announcesPerPage = 24;
  static const int _marketsPerPage = 12;
  List<Announce> _filteredAnnounces = [];
  List<Announce> _displayedAnnounces = [];
  List<Market> _filteredMarkets = [];
  List<Market> _displayedMarkets = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedState = 'all';
  int _minPrice = 0;
  int _maxPrice = 10000000;
  String _sortBy = 'date';
  bool _showMarkets = false;
  final Set<String> _selectedCategories = {};
  final Set<String> _selectedMarketCategories = {};
  String _marketSortBy = 'rating';
  double _minRating = 0.0;
  final ScrollController _announceScrollController = ScrollController();
  final ScrollController _marketScrollController = ScrollController();
  final List<Map<String, String>> _states = [
    {'value': 'new', 'label': 'new_condition'},
    {'value': 'like_new', 'label': 'like_new_condition'},
    {'value': 'good', 'label': 'good_condition'},
    {'value': 'second_hand', 'label': 'second_hand_condition'},
    {'value': 'for_parts', 'label': 'for_parts_condition'},
    {'value': 'fresh', 'label': 'fresh_condition'},
    {'value': 'expired', 'label': 'expired_condition'},
  ];

  final List<Map<String, String>> _sortOptions = [
    {'value': 'pertinence', 'label': 'relevance'},
    {'value': 'prix_asc', 'label': 'price_asc'},
    {'value': 'prix_desc', 'label': 'price_desc'},
    {'value': 'date', 'label': 'newest'},
  ];

  @override
  void initState() {
    super.initState();
    _filteredAnnounces = List.from(widget.announces);
    _filteredMarkets = List.from(widget.markets);
    _applyFilters();
    _updateDisplayedItems();
    _searchController.addListener(_onSearchChanged);
    _minPriceController.text = _minPrice.toString();
    _maxPriceController.text = _maxPrice.toString();
  }

  @override
  void didUpdateWidget(ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.announces != oldWidget.announces ||
        widget.markets != oldWidget.markets) {
      setState(() {
        _filteredAnnounces = List.from(widget.announces);
        _filteredMarkets = List.from(widget.markets);
        _applyFilters();
        _updateDisplayedItems();
      });
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _announceScrollController.dispose();
    _marketScrollController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
    _applyFilters();
  }

  String removeDiacriticsFunction(String input) {
    return removeDiacritics(input.toLowerCase());
  }

  void _applyFilters() {
    setState(() {
      if (_showMarkets) {
        _filteredMarkets = widget.markets.where((market) {
          final query = removeDiacriticsFunction(_searchQuery);
          final name = removeDiacriticsFunction(market.name);
          final description = removeDiacriticsFunction(market.description);

          final matchesSearch =
              query.isEmpty ||
              name.contains(query) ||
              description.contains(query);

          final matchesCategory =
              _selectedMarketCategories.isEmpty ||
              _selectedMarketCategories.contains(market.category);
          final matchesRating = market.getAverageRating() >= _minRating;

          return matchesSearch && matchesCategory && matchesRating;
        }).toList();
        _sortMarkets();
      } else {
        _filteredAnnounces = widget.announces.where((announce) {
          final query = removeDiacriticsFunction(_searchQuery);
          final title = removeDiacriticsFunction(announce.title);
          final description = removeDiacriticsFunction(announce.description);

          final matchesSearch =
              query.isEmpty ||
              title.contains(query) ||
              description.contains(query);

          final matchesState =
              _selectedState == 'all' || announce.state == _selectedState;
          final matchesPrice =
              announce.price >= _minPrice && announce.price <= _maxPrice;
          final matchesCategory =
              _selectedCategories.isEmpty ||
              _selectedCategories.contains(announce.category);

          return matchesSearch &&
              matchesState &&
              matchesPrice &&
              matchesCategory;
        }).toList();
        _sortAnnounces();
      }

      _currentPage = 1;
      _updateDisplayedItems();
    });
  }

  void _updateDisplayedItems() {
    if (_showMarkets) {
      final startIndex = (_currentPage - 1) * _marketsPerPage;
      _displayedMarkets = _filteredMarkets
          .skip(startIndex)
          .take(_marketsPerPage)
          .toList();
    } else {
      final startIndex = (_currentPage - 1) * _announcesPerPage;
      _displayedAnnounces = _filteredAnnounces
          .skip(startIndex)
          .take(_announcesPerPage)
          .toList();
    }
  }

  void _goToPage(int page) {
    final maxPage = _showMarkets
        ? (_filteredMarkets.length / _marketsPerPage).ceil()
        : (_filteredAnnounces.length / _announcesPerPage).ceil();

    if (page >= 1 && page <= maxPage) {
      setState(() {
        _currentPage = page;
        _updateDisplayedItems();
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_showMarkets) {
          _marketScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        } else {
          _announceScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  void _sortAnnounces() {
    switch (_sortBy) {
      case 'prix_asc':
        _filteredAnnounces.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'prix_desc':
        _filteredAnnounces.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'date':
        _filteredAnnounces.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      default:
        break;
    }
  }

  void _sortMarkets() {
    switch (_marketSortBy) {
      case 'rating':
        _filteredMarkets.sort(
          (a, b) => b.getAverageRating().compareTo(a.getAverageRating()),
        );
        break;
      case 'name_asc':
        _filteredMarkets.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'name_desc':
        _filteredMarkets.sort((a, b) => b.name.compareTo(a.name));
        break;
      case 'recent':
        _filteredMarkets.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      default:
        _filteredMarkets.sort(
          (a, b) => b.getAverageRating().compareTo(a.getAverageRating()),
        );
    }
  }

  Widget _buildEmptyAnnouncesState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 60, color: Colors.white70),
          const SizedBox(height: 16),
          Text(
            tr('no_announcements_available'),
            style: const TextStyle(fontSize: 18, color: Colors.white70),
          ),
          Text(
            tr('no_announcements_description'),
            style: const TextStyle(fontSize: 14, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMarketsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.store_mall_directory_outlined,
            size: 60,
            color: Colors.white70,
          ),
          const SizedBox(height: 16),
          Text(
            tr('no_shops_available'),
            style: const TextStyle(fontSize: 18, color: Colors.white70),
          ),
          Text(
            tr('no_shops_description'),
            style: const TextStyle(fontSize: 14, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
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
      child: SafeArea(
        top: false,
        child: Scaffold(
          appBar: AppBar(
            title: Obx(
              () => Text(
                tr('explorer_title'),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: textPrimaryColor,
                ),
              ),
            ),
            iconTheme: IconThemeData(color: textPrimaryColor),
            elevation: 0,
          ),
          body: Column(
            children: [
              _buildSearchBar(),
              const SizedBox(height: 10),
              _buildToggleButtons(),
              Expanded(
                child: _showMarkets
                    ? _buildMarketsGrid()
                    : _buildAnnouncesGrid(),
              ),
              const SizedBox(height: 5),
            ],
          ),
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
            hintText: tr('search_hint'),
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

  Widget _buildToggleButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showMarkets = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _announceScrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  });
                });
                _applyFilters();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _showMarkets ? cardBackgroundColor : primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    tr('announcements_tab'),
                    style: GoogleFonts.poppins(
                      color: _showMarkets ? textPrimaryColor : textPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showMarkets = true;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _marketScrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  });
                });
                _applyFilters();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _showMarkets ? primaryColor : cardBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    tr('shops_tab'),
                    style: GoogleFonts.poppins(
                      color: _showMarkets ? textPrimaryColor : textPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncesGrid() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.announces.isEmpty
                    ? tr('no_announcements')
                    : '${_filteredAnnounces.length} ${tr('announces')}',
                style: GoogleFonts.poppins(
                  color: textSecondaryColor,
                  fontSize: 14,
                ),
              ),
              IconButton(
                icon: Icon(Icons.filter_list, color: primaryColor),
                onPressed: widget.announces.isEmpty
                    ? null
                    : _openFilterBottomSheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (widget.announces.isEmpty)
          Expanded(child: _buildEmptyAnnouncesState())
        else if (_filteredAnnounces.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 60, color: Colors.white70),
                  const SizedBox(height: 16),
                  Text(
                    tr('no_announcements_found'),
                    style: const TextStyle(fontSize: 18, color: Colors.white70),
                  ),
                  Text(
                    tr('try_changing_search'),
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView(
              controller: _announceScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              children: [
                LayoutBuilder(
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
                    final itemWidth = (availableWidth - totalSpacing) / columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: List.generate(_displayedAnnounces.length, (
                        index,
                      ) {
                        return SizedBox(
                          width: itemWidth,
                          child: _buildAnnounceCard(_displayedAnnounces[index]),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),

        _buildPaginationControls(),
      ],
    );
  }

  Widget _buildMarketsGrid() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                widget.markets.isEmpty
                    ? tr('no_shops')
                    : '${_filteredMarkets.length} ${tr('shops')}',
                style: GoogleFonts.poppins(
                  color: textSecondaryColor,
                  fontSize: 14,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.filter_list, color: primaryColor),
              onPressed: widget.markets.isEmpty
                  ? null
                  : _openMarketFilterBottomSheet,
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (widget.markets.isEmpty)
          Expanded(child: _buildEmptyMarketsState())
        else if (_filteredMarkets.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.store_mall_directory_outlined,
                    size: 60,
                    color: Colors.white70,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('no_shops_found'),
                    style: const TextStyle(fontSize: 18, color: Colors.white70),
                  ),
                  Text(
                    tr('try_changing_search'),
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              controller: _marketScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: _displayedMarkets.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return _buildMarketCard(_displayedMarkets[index]);
              },
            ),
          ),
        _buildPaginationControls(),
      ],
    );
  }

  Widget _buildAnnounceCard(Announce announce) {
    final relatedProducts = widget.announces.where((a) {
      return a.marketId == announce.marketId;
    }).toList();
    Market market = widget.markets.firstWhere((m) => m.id == announce.marketId);
    Map<String, String> state = _states.firstWhere(
      (s) => s['value'] == announce.state,
    );
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        Get.to(
          () => ProductScreen(
            allAnnounces: widget.announces,
            announce: announce,
            market: market,
            relatedProducts: relatedProducts,
            userData: widget.userData,
          ),
        );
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
              padding: const EdgeInsets.only(right: 12, left: 12, top: 8),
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
                            color: textSecondaryColor,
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
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketCard(Market market) {
    return GestureDetector(
      onTap: () {
        final relatedProducts = widget.announces.where((announce) {
          return announce.marketId == market.id;
        }).toList();
        FocusScope.of(context).unfocus();
        Get.to(
          () => MarketDetailScreen(
            allAnnounces: widget.announces,
            allMarkets: widget.markets,
            market: market,
            products: relatedProducts,
            userData: widget.userData,
            index: 1,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1E2C),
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
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: CachedNetworkImage(
                imageUrl: market.previewImage,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 140,
                  color: Colors.grey[800],
                  child: Center(
                    child: CircularProgressIndicator(
                      color: const Color(0xFF77CAF2),
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Image.asset(
                  'assets/images/shop.png',
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                fadeInDuration: const Duration(milliseconds: 300),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (market.category.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF77CAF2).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tr(market.category),
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF77CAF2),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: textPrimaryColor, width: 2),
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: market.logo,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF77CAF2),
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.store,
                              size: 30,
                              color: const Color(0xFF77CAF2),
                            ),
                            fadeInDuration: Duration(milliseconds: 300),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              market.name,
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Row(
                              children: [
                                Icon(
                                  Iconsax.location,
                                  size: 14,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    market.localization,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            Row(
                              children: [
                                Icon(
                                  Iconsax.star,
                                  size: 14,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  market.getAverageRating().toStringAsFixed(1),
                                  style: GoogleFonts.poppins(
                                    color: textPrimaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '(${market.getNumberOfComments()} ${tr('reviews')})',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    final totalCount = _showMarkets
        ? _filteredMarkets.length
        : _filteredAnnounces.length;
    final itemsPerPage = _showMarkets ? _marketsPerPage : _announcesPerPage;
    final totalPages = (totalCount / itemsPerPage).ceil();
    final currentPage = _currentPage;

    if (totalCount <= itemsPerPage) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios,
              size: 16,
              color: textSecondaryColor,
            ),
            onPressed: currentPage > 1
                ? () => _goToPage(currentPage - 1)
                : null,
            color: currentPage > 1 ? primaryColor : Colors.grey,
          ),

          Text(
            '${tr('page')} $currentPage ${tr('on')} $totalPages',
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
          ),

          IconButton(
            icon: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: textSecondaryColor,
            ),
            onPressed: currentPage < totalPages
                ? () => _goToPage(currentPage + 1)
                : null,
            color: currentPage < totalPages ? primaryColor : Colors.grey,
          ),
        ],
      ),
    );
  }

  void _openFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return FractionallySizedBox(
              heightFactor: 0.8,
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('filters_title'),
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('categories_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: categories.map((category) {
                          final isSelected = _selectedCategories.contains(
                            category['label'],
                          );
                          return FilterChip(
                            avatar: Icon(
                              category['icon'],
                              color: isSelected
                                  ? textPrimaryColor
                                  : category['color'],
                            ),
                            label: Text(tr(category['label_key'] as String)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: category['color'],
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                if (selected) {
                                  _selectedCategories.add(category['label']);
                                } else {
                                  _selectedCategories.remove(category['label']);
                                }
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? category['color']
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('condition_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 50,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: _states.map((state) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: FilterChip(
                                label: Text(tr(state['label']!)),
                                labelStyle: GoogleFonts.poppins(
                                  color: _selectedState == state['value']
                                      ? textPrimaryColor
                                      : textSecondaryColor,
                                ),
                                selected: _selectedState == state['value'],
                                selectedColor: primaryColor,
                                backgroundColor: cardBackgroundColor,
                                onSelected: (bool selected) {
                                  setState(() {
                                    _selectedState = selected
                                        ? state['value']!
                                        : 'all';
                                  });
                                },
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: _selectedState == state['value']
                                        ? primaryColor
                                        : cardBackgroundColor,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Dans _openFilterBottomSheet(), remplacez la section prix par :
                      Text(
                        tr('price_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // RangeSlider
                      RangeSlider(
                        values: RangeValues(
                          _minPrice.toDouble(),
                          _maxPrice.toDouble(),
                        ),
                        min: 0,
                        max: 10000000,
                        divisions: 2000,
                        activeColor: primaryColor,
                        inactiveColor: cardBackgroundColor,
                        labels: RangeLabels(
                          NumberFormat('#,###').format(_minPrice),
                          NumberFormat('#,###').format(_maxPrice),
                        ),
                        onChanged: (RangeValues values) {
                          setState(() {
                            _minPrice = values.start.round();
                            _maxPrice = values.end.round();
                            _minPriceController.text = _minPrice.toString();
                            _maxPriceController.text = _maxPrice.toString();
                          });
                        },
                      ),

                      // Champs de saisie manuelle
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _minPriceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: tr('min_price'),
                                labelStyle: GoogleFonts.poppins(
                                  color: textSecondaryColor,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: primaryColor),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                              onChanged: (value) {
                                if (value.isNotEmpty) {
                                  final newValue =
                                      int.tryParse(value) ?? _minPrice;
                                  setState(() {
                                    _minPrice = newValue.clamp(0, _maxPrice);
                                    _minPriceController.text = _minPrice
                                        .toString();
                                  });
                                }
                              },
                              onEditingComplete: () {
                                // S'assurer que minPrice <= maxPrice
                                if (_minPrice > _maxPrice) {
                                  setState(() {
                                    _minPrice = _maxPrice;
                                    _minPriceController.text = _minPrice
                                        .toString();
                                  });
                                }
                                FocusScope.of(context).nextFocus();
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: _maxPriceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: tr('max_price'),
                                labelStyle: GoogleFonts.poppins(
                                  color: textSecondaryColor,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: primaryColor),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                              onChanged: (value) {
                                if (value.isNotEmpty) {
                                  final newValue =
                                      int.tryParse(value) ?? _maxPrice;
                                  setState(() {
                                    _maxPrice = newValue.clamp(
                                      _minPrice,
                                      10000000,
                                    );
                                    _maxPriceController.text = _maxPrice
                                        .toString();
                                  });
                                }
                              },
                              onEditingComplete: () {
                                // S'assurer que maxPrice >= minPrice
                                if (_maxPrice < _minPrice) {
                                  setState(() {
                                    _maxPrice = _minPrice;
                                    _maxPriceController.text = _maxPrice
                                        .toString();
                                  });
                                }
                                FocusScope.of(context).unfocus();
                              },
                            ),
                          ),
                        ],
                      ),

                      // Affichage formaté des prix
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${NumberFormat('#,###').format(_minPrice)} FCFA',
                            style: GoogleFonts.poppins(
                              color: textSecondaryColor,
                            ),
                          ),
                          Text(
                            '${NumberFormat('#,###').format(_maxPrice)} FCFA',
                            style: GoogleFonts.poppins(
                              color: textSecondaryColor,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        tr('sort_by_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._sortOptions.map((option) {
                        return RadioListTile<String>(
                          title: Text(
                            tr(option['label']!),
                            style: GoogleFonts.poppins(color: textPrimaryColor),
                          ),
                          value: option['value']!,
                          groupValue: _sortBy,
                          onChanged: (String? value) {
                            setState(() {
                              _sortBy = value!;
                            });
                          },
                          activeColor: primaryColor,
                          fillColor: WidgetStateProperty.all(primaryColor),
                        );
                      }),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedState = 'all';
                                  _minPrice = 0;
                                  _maxPrice = 10000000;
                                  _sortBy = 'pertinence';
                                  _selectedCategories.clear();
                                  _minPriceController.text = _minPrice
                                      .toString();
                                  _maxPriceController.text = _maxPrice
                                      .toString();
                                });
                                Navigator.pop(context);
                                _applyFilters();
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: primaryColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                tr('reset_button'),
                                style: GoogleFonts.poppins(
                                  color: primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _applyFilters();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                tr('apply_button'),
                                style: GoogleFonts.poppins(
                                  color: textPrimaryColor,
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
              ),
            );
          },
        );
      },
    ).whenComplete(_applyFilters);
  }

  void _openMarketFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return FractionallySizedBox(
              heightFactor: 0.8,
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('market_filters_title'),
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('categories_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: categories.map((category) {
                          final isSelected = _selectedMarketCategories.contains(
                            category['label'],
                          );
                          return FilterChip(
                            avatar: Icon(
                              category['icon'],
                              color: isSelected
                                  ? textPrimaryColor
                                  : category['color'],
                            ),
                            label: Text(tr(category['label_key'] as String)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: category['color'],
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                if (selected) {
                                  _selectedMarketCategories.add(
                                    category['label'],
                                  );
                                } else {
                                  _selectedMarketCategories.remove(
                                    category['label'],
                                  );
                                }
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? category['color']
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('min_rating_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Slider(
                        value: _minRating,
                        min: 0,
                        max: 5,
                        divisions: 5,
                        activeColor: primaryColor,
                        inactiveColor: cardBackgroundColor,
                        label: _minRating.toStringAsFixed(1),
                        onChanged: (double value) {
                          setState(() {
                            _minRating = value;
                          });
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '0 ${tr('stars')}',
                            style: GoogleFonts.poppins(
                              color: textSecondaryColor,
                            ),
                          ),
                          Text(
                            '${_minRating.toStringAsFixed(1)} ${tr('stars')}',
                            style: GoogleFonts.poppins(color: primaryColor),
                          ),
                          Text(
                            '5 ${tr('stars')}',
                            style: GoogleFonts.poppins(
                              color: textSecondaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('sort_by_label'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Column(
                        children: [
                          RadioListTile<String>(
                            title: Text(
                              tr('best_rating'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                            ),
                            value: 'rating',
                            groupValue: _marketSortBy,
                            onChanged: (String? value) {
                              setState(() {
                                _marketSortBy = value!;
                              });
                            },
                            activeColor: primaryColor,
                          ),
                          RadioListTile<String>(
                            title: Text(
                              tr('name_asc'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                            ),
                            value: 'name_asc',
                            groupValue: _marketSortBy,
                            onChanged: (String? value) {
                              setState(() {
                                _marketSortBy = value!;
                              });
                            },
                            activeColor: primaryColor,
                          ),
                          RadioListTile<String>(
                            title: Text(
                              tr('name_desc'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                            ),
                            value: 'name_desc',
                            groupValue: _marketSortBy,
                            onChanged: (String? value) {
                              setState(() {
                                _marketSortBy = value!;
                              });
                            },
                            activeColor: primaryColor,
                          ),
                          RadioListTile<String>(
                            title: Text(
                              tr('recent'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                              ),
                            ),
                            value: 'recent',
                            groupValue: _marketSortBy,
                            onChanged: (String? value) {
                              setState(() {
                                _marketSortBy = value!;
                              });
                            },
                            activeColor: primaryColor,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedMarketCategories.clear();
                                  _minRating = 0.0;
                                  _marketSortBy = 'rating';
                                });
                                Navigator.pop(context);
                                _applyFilters();
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: primaryColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                tr('reset_button'),
                                style: GoogleFonts.poppins(
                                  color: primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _applyFilters();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                tr('apply_button'),
                                style: GoogleFonts.poppins(
                                  color: textPrimaryColor,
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
              ),
            );
          },
        );
      },
    ).whenComplete(_applyFilters);
  }
}
