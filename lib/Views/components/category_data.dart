import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconsax/iconsax.dart';

final List<Map<String, dynamic>> categories = [
  {
    'icon': Iconsax.brush,
    'label_key': 'accessories',
    'label': 'accessories',
    'color': Color(0xFFB7950B),
  },
  {
    'icon': Icons.directions_car,
    'label_key': 'automobile',
    'label': 'automobile',
    'color': Color(0xFF2980B9),
  },
  {
    'icon': Iconsax.user_octagon,
    'label_key': 'baby_kids',
    'label': 'baby_kids',
    'color': Color(0xFFE67E22),
  },
  {
    'icon': Iconsax.emoji_happy,
    'label_key': 'beauty',
    'label': 'beauty',
    'color': Color(0xFF9C51B6),
  },
  {
    'icon': Iconsax.brush_2,
    'label_key': 'cosmetics',
    'label': 'cosmetics',
    'color': Color(0xFFF5B041),
  },
  {
    'icon': Iconsax.cpu,
    'label_key': 'electronics',
    'label': 'electronics',
    'color': Color(0xFF4A90E2),
  },
  {
    'icon': Icons.lightbulb,
    'label_key': 'energy',
    'label': 'energy',
    'color': Color(0xFFF39C12),
  },
  {
    'icon': Iconsax.tag,
    'label_key': 'fashion',
    'label': 'fashion',
    'color': Color(0xFFE74C3C),
  },
  {
    'icon': Icons.fastfood,
    'label_key': 'food',
    'label': 'food',
    'color': Color(0xFF2ECC71),
  },
  {
    'icon': Icons.weekend,
    'label_key': 'furniture_mobility',
    'label': 'Meuble & Mobilier',
    'color': Color(0xFFD35400),
  },
  {
    'icon': Iconsax.gift,
    'label_key': 'gifts',
    'label': 'gifts',
    'color': Color(0xFF9B59B6),
  },
  {
    'icon': Icons.kitchen,
    'label_key': 'home_appliances',
    'label': 'home_appliances',
    'color': Color(0xFF1ABC9C),
  },
  {
    'icon': Icons.home_work,
    'label_key': 'home_office',
    'label': 'home_office',
    'color': Color(0xFF2C3E50),
  },
  {
    'icon': Iconsax.shopping_bag,
    'label_key': 'lingerie',
    'label': 'lingerie',
    'color': Color(0xFFAF7AC5),
  },
  {
    'icon': Iconsax.box,
    'label_key': 'misc',
    'label': 'misc',
    'color': Color(0xFF34495E),
  },
  {
    'icon': Iconsax.wifi,
    'label_key': 'networks_internet',
    'label': 'networks_internet',
    'color': Color(0xFF16A085),
  },
  {
    'icon': Icons.more_horiz,
    'label_key': 'others',
    'label': 'others',
    'color': Color(0xFF7F8C8D),
  },
  {
    'icon': Icons.cake,
    'label_key': 'pastry',
    'label': 'pastry',
    'color': Color(0xFFFFA07A),
  },
  {
    'icon': Icons.local_florist,
    'label_key': 'perfumery',
    'label': 'perfumery',
    'color': Color(0xFFB5651D),
  },
  {
    'icon': Icons.local_pharmacy,
    'label_key': 'pharmacy',
    'label': 'pharmacy',
    'color': Color(0xFF27AE60),
  },
  {
    'icon': Icons.checkroom,
    'label_key': 'ready_to_wear',
    'label': 'ready_to_wear',
    'color': Color(0xFFFF6F61),
  },
  {
    'icon': Iconsax.support,
    'label_key': 'services',
    'label': 'services',
    'color': Color(0xFF16A085),
  },
  {
    'icon': Iconsax.brush,
    'label_key': 'styling',
    'label': 'styling',
    'color': Color(0xFF8E44AD),
  },
];

Future<void> showCategorySelector({
  required BuildContext context,
  required String selectedCategory,
  required void Function(Map<String, dynamic> category) onSelect,
  Color? primaryColor,
  Color? backgroundColor,
  Color? cardColor,
  Color? textPrimaryColor,
  Color? textSecondaryColor,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) => _CategorySelectorContent(
        selectedCategory: selectedCategory,
        onSelect: onSelect,
        primaryColor: primaryColor,
        backgroundColor: backgroundColor,
        cardColor: cardColor,
        textPrimaryColor: textPrimaryColor,
        textSecondaryColor: textSecondaryColor,
        scrollController: scrollController,
      ),
    ),
  );
}

class _CategorySelectorContent extends StatefulWidget {
  final String selectedCategory;
  final void Function(Map<String, dynamic>) onSelect;
  final Color? primaryColor;
  final Color? backgroundColor;
  final Color? cardColor;
  final Color? textPrimaryColor;
  final Color? textSecondaryColor;
  final ScrollController? scrollController;

  const _CategorySelectorContent({
    required this.selectedCategory,
    required this.onSelect,
    this.primaryColor,
    this.backgroundColor,
    this.cardColor,
    this.textPrimaryColor,
    this.textSecondaryColor,
    this.scrollController,
  });

  @override
  State<_CategorySelectorContent> createState() =>
      _CategorySelectorContentState();
}

class _CategorySelectorContentState extends State<_CategorySelectorContent> {
  String _search = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = widget.primaryColor ?? const Color(0xFF77CAF2);
    final cardColor = widget.cardColor ?? const Color(0xFF0C1E2C);
    final textPrimaryColor = widget.textPrimaryColor ?? Colors.black;
    final textSecondaryColor = widget.textSecondaryColor ?? Colors.white70;

    final filtered = categories.where(
      (cat) =>
          cat['label'].toString().toLowerCase().contains(_search.toLowerCase()),
    );

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr('selectionnez_categorie'),
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: primaryColor),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.poppins(color: textPrimaryColor),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: cardColor,
                  hintText: tr('rechercher_categorie'),
                  hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
                  prefixIcon: Icon(Icons.search, color: primaryColor),
                  suffixIcon: _search.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear, color: textSecondaryColor),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _search = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                ),
                onChanged: (value) => setState(() => _search = value),
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState(textSecondaryColor, textPrimaryColor)
                  : ListView.builder(
                      controller: widget.scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final category = filtered.elementAt(index);
                        final isSelected =
                            widget.selectedCategory == category['label'];

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              widget.onSelect(category);
                              Navigator.of(context).pop();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (category['color'] as Color).withOpacity(
                                        0.15,
                                      )
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? category['color']
                                          : (category['color'] as Color)
                                                .withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      category['icon'],
                                      color: isSelected
                                          ? textPrimaryColor
                                          : null,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      (category['label_key'] as String).tr(),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: textPrimaryColor,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(Icons.check, color: primaryColor),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color textSecondaryColor, Color textPrimaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.category_outlined,
            size: 64,
            color: textSecondaryColor.withOpacity(0.6),
          ),
          const SizedBox(height: 16),
          Text(
            tr('aucune_categorie_trouvee'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('try_another_query'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
