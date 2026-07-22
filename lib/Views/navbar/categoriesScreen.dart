import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/category_data.dart';
import 'package:kasuwa/config/appTheme.dart';

class CategoriesScreen extends StatefulWidget {
  final List<Announce> announces;
  final List<Market> markets;
  final AppUserData? userData;

  const CategoriesScreen({
    super.key,
    required this.announces,
    required this.markets,
    required this.userData,
  });

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  // Produits en vedette (basés sur les announces)
  List<Announce> get _featuredProducts {
    if (widget.announces.isEmpty) return [];
    return widget.announces.take(3).toList();
  }

  // Fournisseurs vérifiés (basés sur les markets)
  List<Market> get _verifiedSuppliers {
    if (widget.markets.isEmpty) return [];
    return widget.markets
        .where((market) => market.status == 'active')
        .take(3)
        .toList();
  }

  // Nombre de produits par catégorie
  int _getProductCountForCategory(String category) {
    return widget.announces
        .where((announce) => announce.category == category)
        .length;
  }

  // Nombre de fournisseurs par catégorie
  int _getSupplierCountForCategory(String category) {
    return widget.markets.where((market) => market.category == category).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header avec titre
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Color(0xFF0A4170),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Catégories',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Iconsax.search_normal, color: Colors.white),
                    onPressed: () {
                      // Action de recherche
                    },
                  ),
                ],
              ),
            ),

            // Contenu principal avec défilement
            Expanded(
              child: SingleChildScrollView(
                physics: BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section "Pour vous"
                    _buildSectionHeader('Pour vous'),

                    // Catégories principales - grille 2x2 des premières catégories
                    _buildMainCategoriesGrid(),

                    // Section "Toutes les catégories"
                    _buildSectionHeader('Toutes les catégories'),

                    // Liste de toutes les catégories
                    _buildAllCategoriesList(),

                    // Section "Offres spéciales"
                    _buildSectionHeader('Offres spéciales'),

                    // Bannière des offres spéciales
                    _buildSpecialOffersBanner(),

                    // Espace pour la bottom navigation
                    SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: textPrimaryColor,
        ),
      ),
    );
  }

  Widget _buildMainCategoriesGrid() {
    // Prendre les 4 premières catégories
    final featuredCategories = categories.take(4).toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
        ),
        itemCount: featuredCategories.length,
        itemBuilder: (context, index) {
          return _buildCategoryCard(featuredCategories[index]);
        },
      ),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    final productCount = _getProductCountForCategory(category['label']);
    final supplierCount = _getSupplierCountForCategory(category['label']);

    return Material(
      borderRadius: BorderRadius.circular(12),
      color: Colors.white,
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // Naviguer vers la catégorie sélectionnée
          _showCategoryProducts(category);
        },
        child: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: category['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      category['icon'] as IconData,
                      color: category['color'],
                      size: 24,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(category['label']),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$productCount produits',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      '$supplierCount fournisseurs',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedProductsCarousel() {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _featuredProducts.length,
        itemBuilder: (context, index) {
          return _buildFeaturedProductCard(_featuredProducts[index]);
        },
      ),
    );
  }

  Widget _buildFeaturedProductCard(Announce announce) {
    final market = widget.markets.firstWhere(
      (m) => m.id == announce.marketId,
      orElse: () => Market(
        id: "",
        ownerId: "",
        name: "Fournisseur inconnu",
        description: "",
        localization: "",
        logo: "",
        previewImage: "",
        category: "",
        phoneNumber: "",
        status: "",
        statusInfos: "",
        createdAt: DateTime.now(),
        reviews: [],
        views: 0,
        seeStats: "expired",
        seeStatsDate: DateTime.now(),
      ),
    );

    return Container(
      width: 280,
      margin: EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image du produit
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              color: Colors.grey[100],
            ),
            child: announce.imageUrls.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.network(
                      announce.imageUrls[0],
                      fit: BoxFit.cover,
                    ),
                  )
                : Center(
                    child: Icon(
                      Iconsax.shopping_bag,
                      size: 50,
                      color: Colors.grey[300],
                    ),
                  ),
          ),

          // Détails du produit
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announce.title.length > 40
                      ? '${announce.title.substring(0, 40)}...'
                      : announce.title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimaryColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${announce.price} DT',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0A4170),
                      ),
                    ),
                    SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Color(0xFF0A4170).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'MOQ: 1',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Color(0xFF0A4170),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Iconsax.verify, size: 14, color: Colors.green),
                    SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.green,
                      ),
                    ),
                    Spacer(),
                    Text(
                      market.name.length > 15
                          ? '${market.name.substring(0, 15)}...'
                          : market.name,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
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

  Widget _buildVerifiedSuppliers() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: _verifiedSuppliers.map((supplier) {
          return _buildSupplierCard(supplier);
        }).toList(),
      ),
    );
  }

  Widget _buildSupplierCard(Market market) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          // Naviguer vers les détails du fournisseur
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey[200]!, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipOval(
                  child: market.logo.isNotEmpty
                      ? Image.network(market.logo, fit: BoxFit.cover)
                      : Icon(Icons.store, size: 30, color: Colors.grey[400]),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          market.name,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Iconsax.verify, size: 16, color: Colors.green),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      market.description.length > 60
                          ? '${market.description.substring(0, 60)}...'
                          : market.description,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Iconsax.arrow_right_3, color: Colors.grey[400], size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllCategoriesList() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: categories.map((category) {
          return _buildCategoryListItem(category);
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryListItem(Map<String, dynamic> category) {
    final productCount = _getProductCountForCategory(category['label']);

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          _showCategoryProducts(category);
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16, horizontal: 0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey[200]!, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: category['color'].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  category['icon'] as IconData,
                  color: category['color'],
                  size: 22,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(category['label']),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        Text(
                          '$productCount',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0A4170),
                          ),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'produits',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    // if (hasSubCategories && subCats.isNotEmpty)
                    //   Padding(
                    //     padding: EdgeInsets.only(top: 4),
                    //     child: Text(
                    //       _formatSubcategories(subCats),
                    //       style: GoogleFonts.poppins(
                    //         fontSize: 12,
                    //         color: Colors.grey[600],
                    //       ),
                    //       maxLines: 2,
                    //       overflow: TextOverflow.ellipsis,
                    //     ),
                    //   ),
                  ],
                ),
              ),
              Icon(Iconsax.arrow_right_3, color: Colors.grey[400], size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialOffersBanner() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A4170), Color(0xFF1E5A9C)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Iconsax.tag, size: 40, color: Colors.white),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Offres spéciales du moment',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Jusqu\'à -50% sur les produits sélectionnés',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Iconsax.arrow_right_3, color: Colors.white, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[50],
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 50, color: Colors.grey[400]),
            SizedBox(height: 12),
            Text(
              message,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _formatSubcategories(List<String> subcategories) {
    if (subcategories.isEmpty) return 'Aucune sous-catégorie';
    if (subcategories.length <= 3) {
      return subcategories.join(', ');
    }
    return '${subcategories.take(3).join(', ')}... Voir plus';
  }

  void _showCategoryProducts(Map<String, dynamic> category) {
    // Naviguer vers la page des produits de cette catégorie
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Header de la modal
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Color(0xFF0A4170),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(category['label']),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Contenu de la modal
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_getProductCountForCategory(category['label'])} produits disponibles',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 16),
                      // Liste des produits de cette catégorie
                      ...widget.announces
                          .where(
                            (announce) =>
                                announce.category == category['label'],
                          )
                          .take(10)
                          .map(
                            (announce) => ListTile(
                              leading: CircleAvatar(
                                backgroundColor: category['color'].withOpacity(
                                  0.1,
                                ),
                                child: Icon(
                                  category['icon'] as IconData,
                                  color: category['color'],
                                ),
                              ),
                              title: Text(
                                announce.title,
                                style: GoogleFonts.poppins(
                                  color: textPrimaryColor,
                                ),
                              ),
                              subtitle: Text(
                                '${announce.price} DT',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0A4170),
                                ),
                              ),
                              trailing: Icon(Iconsax.arrow_right_3, size: 16),
                            ),
                          )
                          .toList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
