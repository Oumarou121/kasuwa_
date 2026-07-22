import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/databaseConfig.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/configuration.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/chats/chatListScreen.dart';
import 'package:kasuwa/Views/components/addUserScreen.dart';
import 'package:kasuwa/Views/components/configDialog.dart';
import 'package:kasuwa/Views/components/showUserDetails.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:easy_localization/easy_localization.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kasuwa/config/appTheme.dart';

class SuperDashBoardScreen extends StatefulWidget {
  final AppUserData? userData;
  final List<Market> markets;
  final List<Announce> announces;
  final Configuration configuration;

  const SuperDashBoardScreen({
    super.key,
    required this.userData,
    required this.markets,
    required this.announces,
    required this.configuration,
  });

  @override
  State<SuperDashBoardScreen> createState() => _SuperDashBoardScreenState();
}

class _SuperDashBoardScreenState extends State<SuperDashBoardScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<AppUserData>> _usersStream;
  final List<AppUserData> _allUsers = [];
  String _searchQuery = '';
  String _filterRole = 'all';
  String _filterStatus = 'all';
  String? _selectedUserType;
  String? _selectedUserStatus;
  String? _selectedShopStatus;
  String? _selectedSeeStatsStatus;
  String? _selectedAccountStatus;
  String _sortBy = 'custom_role';

  @override
  void initState() {
    super.initState();
    _usersStream = _adminService.getUsersStream().doOnData(_handleNewData);
  }

  void _handleNewData(List<AppUserData> users) {
    setState(() {
      _allUsers
        ..clear()
        ..addAll(users);
    });
  }

  Map<String, int> get _userStats {
    final clients = _allUsers
        .where((user) => user.userSettings.role == 'client')
        .length;
    final vendors = _allUsers
        .where((user) => user.userSettings.role == 'vendor')
        .length;
    final admins = _allUsers
        .where((user) => user.userSettings.role == 'admin')
        .length;

    return {
      'total': _allUsers.length,
      'clients': clients,
      'vendors': vendors,
      'admins': admins,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: darkColor,
            appBar: AppBar(
              backgroundColor: darkColor,
              elevation: 0,
              title: Text(
                tr('super_admin_dashboard'),
                style: TextStyle(
                  color: textPrimaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                PopupMenuButton<int>(
                  color: cardBackgroundColor,
                  icon: Icon(Icons.more_horiz, color: textPrimaryColor),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 1,
                      child: ListTile(
                        leading: Icon(Iconsax.user_add, color: primaryColor),
                        title: Text(tr('add_user')),
                      ),
                    ),
                    PopupMenuItem(
                      value: 2,
                      child: ListTile(
                        leading: Icon(Iconsax.setting, color: primaryColor),
                        title: Text(tr('configuration')),
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 1) {
                      Get.to(() => AddUserScreen());
                    } else if (value == 2) {
                      Get.to(
                        () => ConfigPage(
                          currentConfig: widget.configuration,
                          configService: ConfigService(),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            body: StreamBuilder<List<AppUserData>>(
              stream: _usersStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  debugPrint(snapshot.error.toString());
                  return Center(
                    child: Text(
                      tr('error_occurred'),
                      style: TextStyle(color: textPrimaryColor),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StreamBuilder(
                        stream: _adminService.guestCountStream(),
                        builder: (context, snapshot) {
                          final guestCount = snapshot.data ?? 0;
                          return _buildStatsSection(guestCount);
                        },
                      ),

                      const SizedBox(height: 20),

                      _buildFilterSection(),

                      const SizedBox(height: 20),

                      Expanded(child: _buildUsersList()),
                    ],
                  ),
                );
              },
            ),
          ),
          _buildContactButton(),
        ],
      ),
    );
  }

  Widget _buildContactButton() {
    return Positioned(
      bottom: 40,
      right: 16,
      child: FloatingActionButton(
        heroTag: "super_admin_message",
        onPressed: () => Get.to(
          () => ChatListScreen(
            allAnnounces: widget.announces,
            userData: widget.userData,
            allMarkets: widget.markets,
            myMarket: null,
          ),
        ),
        backgroundColor: const Color(0xFF77CAF2),
        child: const Icon(Iconsax.messages, size: 24),
      ),
    );
  }

  Widget _buildStatsSection(int guestCount) {
    final stats = _userStats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('user_overview'),
          style: TextStyle(
            color: textPrimaryColor,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 150,
          child: GridView.count(
            scrollDirection: Axis.horizontal,
            crossAxisCount: 1,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1,
            children: [
              _StatCard(
                title: tr('total'),
                value: (stats['total']! + guestCount).toString(),
                maxValue: stats['total']! + guestCount,
                icon: Icons.people_alt_rounded,
                color: primaryColor,
                textPrimaryColor: textPrimaryColor,
                cardColor: cardBackgroundColor,
              ),

              _StatCard(
                title: tr('guests'),
                value: guestCount.toString(),
                maxValue: stats['total']! + guestCount,
                icon: Icons.person_outline_rounded,
                color: Colors.orange,
                textPrimaryColor: textPrimaryColor,
                cardColor: cardBackgroundColor,
              ),

              _StatCard(
                title: tr('clients'),
                value: stats['clients'].toString(),
                maxValue: stats['total']!,
                icon: Icons.person_rounded,
                color: Colors.blue,
                textPrimaryColor: textPrimaryColor,
                cardColor: cardBackgroundColor,
              ),

              _StatCard(
                title: tr('vendors'),
                value: stats['vendors'].toString(),
                maxValue: stats['total']!,
                icon: Icons.store_rounded,
                color: Colors.green,
                textPrimaryColor: textPrimaryColor,
                cardColor: cardBackgroundColor,
              ),

              _StatCard(
                title: tr('admins'),
                value: stats['admins'].toString(),
                maxValue: stats['total']!,
                icon: Icons.admin_panel_settings_rounded,
                color: Colors.purple,
                textPrimaryColor: textPrimaryColor,
                cardColor: cardBackgroundColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSection() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: tr('search_user_hint'),
              hintStyle: TextStyle(color: textSecondaryColor),
              prefixIcon: Icon(Icons.search, color: textSecondaryColor),
              filled: true,
              fillColor: cardBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 16,
              ),
            ),
            style: TextStyle(color: textPrimaryColor),
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: _openUserFilterBottomSheet,
          icon: Icon(Icons.filter_list, color: primaryColor),
          tooltip: tr('filter'),
        ),
      ],
    );
  }

  void _openUserFilterBottomSheet() {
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
                        tr('filter_users'),
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        tr('user_type'),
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
                        children: ['admin', 'vendor', 'client'].map((type) {
                          final isSelected = _selectedUserType == type;
                          return FilterChip(
                            label: Text(tr(type)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: primaryColor,
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                _selectedUserType = selected ? type : null;
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        tr('user_status'),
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
                        children: ['pending', 'rejected', 'check'].map((
                          status,
                        ) {
                          final isSelected = _selectedUserStatus == status;
                          return FilterChip(
                            label: Text(tr(status)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: primaryColor,
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                _selectedUserStatus = selected ? status : null;
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        tr('user_account_status'),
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
                        children: ['suspended', 'non_suspended'].map((status) {
                          final isSelected = _selectedAccountStatus == status;
                          return FilterChip(
                            label: Text(tr(status)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: primaryColor,
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                _selectedAccountStatus = selected
                                    ? status
                                    : null;
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        tr('shop_status'),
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
                        children: ['pending', 'valid', 'blocked'].map((status) {
                          final isSelected = _selectedShopStatus == status;
                          return FilterChip(
                            label: Text(tr(status)),
                            labelStyle: GoogleFonts.poppins(
                              color: isSelected
                                  ? textPrimaryColor
                                  : textSecondaryColor,
                            ),
                            selected: isSelected,
                            selectedColor: primaryColor,
                            backgroundColor: cardBackgroundColor,
                            onSelected: (bool selected) {
                              setState(() {
                                _selectedShopStatus = selected ? status : null;
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : cardBackgroundColor,
                              ),
                            ),
                            checkmarkColor: textPrimaryColor,
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        tr('see_stats_status'),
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
                        children: ["pending", "expired", "allowed", "denied"]
                            .map((status) {
                              final isSelected =
                                  _selectedSeeStatsStatus == status;
                              return FilterChip(
                                label: Text(tr(status)),
                                labelStyle: GoogleFonts.poppins(
                                  color: isSelected
                                      ? textPrimaryColor
                                      : textSecondaryColor,
                                ),
                                selected: isSelected,
                                selectedColor: primaryColor,
                                backgroundColor: cardBackgroundColor,
                                onSelected: (bool selected) {
                                  setState(() {
                                    _selectedSeeStatsStatus = selected
                                        ? status
                                        : null;
                                  });
                                },
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: isSelected
                                        ? primaryColor
                                        : cardBackgroundColor,
                                  ),
                                ),
                                checkmarkColor: textPrimaryColor,
                              );
                            })
                            .toList(),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        tr('sort_by'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...[
                        {'label': 'sort_custom_role', 'value': 'custom_role'},
                        {'label': 'sort_newest', 'value': 'newest'},
                        {'label': 'sort_oldest', 'value': 'oldest'},
                        {'label': 'sort_az', 'value': 'az'},
                        {'label': 'sort_za', 'value': 'za'},
                      ].map((option) {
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
                        );
                      }),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedUserType = null;
                                  _selectedUserStatus = null;
                                  _selectedShopStatus = null;
                                  _selectedSeeStatsStatus = null;
                                  _sortBy = 'newest';
                                });
                                Navigator.pop(context);
                                _applyUserFilters();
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
                                _applyUserFilters();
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
    ).whenComplete(_applyUserFilters);
  }

  List<AppUserData> get _filteredUsers {
    List<AppUserData> filtered = _allUsers.where((user) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase());

      String roleFilter = _filterRole;
      if ((_selectedUserStatus != null ||
              _selectedShopStatus != null ||
              _selectedSeeStatsStatus != null) &&
          roleFilter == 'all') {
        roleFilter = 'vendor';
      }
      final matchesRole =
          roleFilter == 'all' ||
          user.userSettings.role.toLowerCase() == roleFilter.toLowerCase();

      final matchesStatus =
          _filterStatus == 'all' ||
          user.userSettings.status.toLowerCase() == _filterStatus.toLowerCase();

      bool matchesAccount = true;
      if (_selectedAccountStatus == 'suspended') {
        matchesAccount = (user.isActive == false);
      } else if (_selectedAccountStatus == 'active') {
        matchesAccount = (user.isActive == true);
      }

      bool matchesShopStatus = true;
      if (_selectedShopStatus != null && user.userSettings.role == 'vendor') {
        final userMarket = widget.markets.firstWhereOrNull(
          (market) => market.id == user.marketId,
        );
        matchesShopStatus = userMarket?.status == _selectedShopStatus;
      }

      bool matchesSeeStatsStatus = true;
      if (_selectedSeeStatsStatus != null &&
          user.userSettings.role == 'vendor') {
        final userMarket = widget.markets.firstWhereOrNull(
          (market) => market.id == user.marketId,
        );
        matchesSeeStatsStatus =
            userMarket != null &&
            userMarket.seeStats == _selectedSeeStatsStatus;
      }

      return matchesSearch &&
          matchesRole &&
          matchesStatus &&
          matchesShopStatus &&
          matchesSeeStatsStatus &&
          matchesAccount;
    }).toList();

    filtered = _sortUsers(filtered);

    return filtered;
  }

  List<AppUserData> _sortUsers(List<AppUserData> users) {
    switch (_sortBy) {
      case 'custom_role':
        final order = {'admin': 0, 'client': 1, 'vendor': 2};
        users.sort(
          (a, b) => order[a.userSettings.role]!.compareTo(
            order[b.userSettings.role]!,
          ),
        );
        break;

      case 'newest':
        users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;

      case 'oldest':
        users.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;

      case 'az':
        users.sort((a, b) => a.name.compareTo(b.name));
        break;

      case 'za':
        users.sort((a, b) => b.name.compareTo(a.name));
        break;
    }
    return users;
  }

  void _applyUserFilters() {
    setState(() {
      _filterRole = _selectedUserType ?? 'all';
      _filterStatus = _selectedUserStatus ?? 'all';
    });
  }

  Widget _buildUsersList() {
    if (_filteredUsers.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isNotEmpty || _filterRole != 'all'
              ? tr('no_users_found')
              : tr('no_users_registered'),
          style: TextStyle(color: textSecondaryColor),
        ),
      );
    }

    return ListView.builder(
      itemCount: _filteredUsers.length,
      itemBuilder: (context, index) {
        final user = _filteredUsers[index];

        Market? market1 = widget.markets.firstWhereOrNull(
          (m) => m.id == user.marketId,
        );

        Market? market2 = widget.markets.firstWhereOrNull(
          (m) => m.id == user.previewMarketId,
        );

        final announces1 = widget.announces
            .where((a) => a.marketId == user.marketId)
            .toList();

        final announces2 = widget.announces
            .where((a) => a.marketId == user.previewMarketId)
            .toList();
        return _UserCard(
          user: user,
          primaryColor: primaryColor,
          cardBackgroundColor: cardBackgroundColor,
          textPrimaryColor: textPrimaryColor,
          textSecondaryColor: textSecondaryColor,
          onTap: () =>
              _showUserDetails(user, market1, announces1, market2, announces2),
        );
      },
    );
  }

  void _showUserDetails(
    AppUserData user,
    Market? market1,
    List<Announce> announces1,
    Market? market2,
    List<Announce> announces2,
  ) {
    Get.to(
      () => UserDetailsScreen(
        allAnnounces: widget.announces,
        user: user,
        market: market1,
        announces: announces1,
        market2: market2,
        announces2: announces2,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final int maxValue;
  final IconData icon;
  final Color color;
  final Color textPrimaryColor;
  final Color cardColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.maxValue,
    required this.icon,
    required this.color,
    required this.textPrimaryColor,
    required this.cardColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cardColor, cardColor.withOpacity(0.8)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 10),

                Flexible(
                  child: Text(
                    title.toUpperCase(),
                    softWrap: true,
                    style: TextStyle(
                      color: textPrimaryColor.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            Center(
              child: Text(
                value,
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),

            const SizedBox(height: 10),
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _calculateProgressFactor(
                  int.parse(value),
                  maxValue,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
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

  double _calculateProgressFactor(int value, int maxValue) {
    if (maxValue == 0) return 0.0;
    return value / maxValue;
  }
}

class _UserCard extends StatelessWidget {
  final AppUserData user;
  final Color primaryColor;
  final Color cardBackgroundColor;
  final Color textPrimaryColor;
  final Color textSecondaryColor;
  final VoidCallback onTap;

  const _UserCard({
    required this.user,
    required this.primaryColor,
    required this.cardBackgroundColor,
    required this.textPrimaryColor,
    required this.textSecondaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1E2C),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF77CAF2), Color(0xFFE67E22)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 54,
                  height: 54,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: textPrimaryColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: user.userSettings.profileUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: user.userSettings.profileUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF77CAF2),
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.broken_image,
                              color: Colors.grey[400]!,
                            ),
                            fadeInDuration: Duration(milliseconds: 300),
                          )
                        : Center(
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: textPrimaryColor,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: GoogleFonts.poppins(
                      color: textPrimaryColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getRoleColor(user.userSettings.role).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tr(user.userSettings.role),
                style: TextStyle(
                  color: _getRoleColor(user.userSettings.role),
                  fontSize: 12,
                ),
              ),
            ),

            // if (user.userSettings.role == "vendor")
            //   _buildVerificationStatus(userData),
          ],
        ),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'vendor':
        return Colors.green;
      case 'client':
        return Colors.blue;
      default:
        return primaryColor;
    }
  }
}

extension _StreamExtension<T> on Stream<T> {
  Stream<T> doOnData(void Function(T data) onData) {
    return map((data) {
      onData(data);
      return data;
    });
  }
}
