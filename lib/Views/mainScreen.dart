import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/databaseConfig.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/configuration.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/chats/chatListScreen.dart';
import 'package:kasuwa/Views/components/loading.dart';
import 'package:kasuwa/Views/navbar/categoriesScreen.dart';
import 'package:kasuwa/Views/navbar/dashboardScreen.dart';
import 'package:kasuwa/Views/navbar/homeScreen.dart';
import 'package:kasuwa/Views/navbar/maintenanceScreen.dart';
import 'package:kasuwa/Views/navbar/myMarketScreen.dart';
import 'package:kasuwa/Views/navbar/profileScreen.dart';
import 'package:kasuwa/Views/navbar/superDashboardScreen.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:persistent_bottom_nav_bar/persistent_bottom_nav_bar.dart';
import 'package:rxdart/rxdart.dart';
import 'package:get/get.dart' hide Rx;

class SplashWrapper extends StatefulWidget {
  final int initialIndex;
  const SplashWrapper({super.key, required this.initialIndex});

  @override
  State<SplashWrapper> createState() => _SplashWrapperState();
}

class _SplashWrapperState extends State<SplashWrapper> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _ready = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 800),
      transitionBuilder: (child, animation) {
        final offsetAnimation = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(animation);

        return SlideTransition(position: offsetAnimation, child: child);
      },
      child: _ready
          ? MainScreen(initialIndex: widget.initialIndex)
          : const LoadingScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  final int initialIndex;
  const MainScreen({super.key, required this.initialIndex});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  DateTime? lastPressed;
  late PersistentTabController _controller;

  final MarketService _marketService = MarketService();
  final AnnounceService _announceService = AnnounceService();
  final ConfigService _configService = ConfigService();

  Stream<Map<String, dynamic>> get _combinedStream {
    final authStream = FirebaseAuth.instance.authStateChanges();

    final userStream = authStream.switchMap((user) {
      if (user == null) return Stream.value(null);
      return DatabaseService(user.uid).user;
    });

    final marketStream = _marketService.markets;
    final announceStream = _announceService.announces;
    final configStream = _configService.streamConfig;

    return Rx.combineLatest4(
      userStream,
      marketStream,
      announceStream,
      configStream,
      (
        AppUserData? userData,
        List<Market> markets,
        List<Announce> announces,
        Configuration config,
      ) {
        return {
          'user': userData,
          'markets': markets,
          'announces': announces,
          'role': userData?.userSettings.role ?? 'guest',
          'configuration': config,
        };
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = PersistentTabController(initialIndex: widget.initialIndex);
    MainScreenController.instance.controller = _controller;
  }

  // ----------------------------------------------------------
  //   FILTRES SANS RÉGION
  // ----------------------------------------------------------

  List<Market> _filterMarkets(List<Market> markets, AppUserData? userData) {
    final isAdultUser =
        userData?.userSettings.isOver18 == true ||
        userData?.userSettings.role != 'client';

    return markets.where((market) {
      if (market.category == 'lingerie' && !isAdultUser) return false;
      return true; // aucune région
    }).toList();
  }

  List<Announce> _filterAnnounces(
    List<Announce> announces,
    List<Market> markets,
    AppUserData? userData,
  ) {
    final isAdultUser = userData?.userSettings.isOver18 ?? false;

    return announces.where((announce) {
      try {
        final market = markets.firstWhere(
          (m) => m.id == announce.marketId,
          orElse: () => Market(
            id: '',
            ownerId: "",
            name: '',
            description: '',
            localization: '',
            logo: '',
            previewImage: '',
            category: '',
            phoneNumber: '',
            status: '',
            statusInfos: '',
            createdAt: DateTime.now(),
            reviews: [],
            views: 0,
            seeStats: "expired",
            seeStatsDate: DateTime.now(),
          ),
        );

        if ((announce.category == 'lingerie' ||
                market.category == 'lingerie') &&
            !isAdultUser) {
          return false;
        }

        return true; // aucune région
      } catch (e) {
        return false;
      }
    }).toList();
  }

  // ----------------------------------------------------------
  //   GETTERS
  // ----------------------------------------------------------

  List<Market> getTop10MarketsByRating(
    List<Market> markets,
    AppUserData? userData,
  ) {
    final filtered = _filterMarkets(markets, userData);
    filtered.sort(
      (a, b) => (b.getAverageRating()).compareTo(a.getAverageRating()),
    );
    return filtered.take(10).toList();
  }

  List<Market> getAllMarkets(List<Market> markets, AppUserData? userData) {
    final filtered = _filterMarkets(
      markets,
      userData,
    ).where((a) => a.status == 'valid' || a.status == 'pending').toList();

    filtered.sort(
      (a, b) => (b.getAverageRating()).compareTo(a.getAverageRating()),
    );
    return filtered;
  }

  List<Announce> getAllAnnounces(
    List<Announce> announces,
    List<Market> markets,
    AppUserData? userData,
  ) {
    final filtered = _filterAnnounces(
      announces,
      markets,
      userData,
    ).where((a) => a.status == 'valid').toList();

    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  // ----------------------------------------------------------
  //   UI LOGIC
  // ----------------------------------------------------------

  List<Widget> _buildScreens(Map<String, dynamic> data) {
    final userData = data['user'] as AppUserData?;
    final role = data['role'] as String;

    final markets = data['markets'] as List<Market>;
    final announces = data['announces'] as List<Announce>;
    final config = data['configuration'] as Configuration;

    final allMarkets = getAllMarkets(markets, userData);
    final topMarkets = allMarkets.take(10).toList();

    final allAnnounces = getAllAnnounces(announces, markets, userData);
    final recentAnnounces = allAnnounces.take(24).toList();

    return [
      HomeScreen(
        userData: userData,
        role: role,
        allMarkets: allMarkets,
        markets: topMarkets,
        allAnnounces: announces,
        announces: announces,
        adminNumber: config.adminNumber,
        myMarket: markets.firstWhereOrNull((m) => m.id == userData?.marketId),
      ),

      CategoriesScreen(
        markets: allMarkets,
        announces: allAnnounces,
        userData: userData,
      ),

      if (role == 'guest' || role == 'client')
        ChatListScreen(
          isInNavBar: true,
          userData: userData,
          allAnnounces: allAnnounces,
          allMarkets: markets,
          myMarket: markets.firstWhereOrNull((m) => m.id == userData?.marketId),
        ),

      if (role == 'vendor')
        MyMarketScreen(
          allMarkets: allMarkets,
          allAnnounces: allAnnounces,
          market: (userData!.marketId.isNotEmpty)
              ? markets.firstWhereOrNull((m) => m.id == userData.marketId)
              : null,
          announces: announces
              .where((a) => a.marketId == userData.marketId)
              .toList(),
          userData: userData,
          adminNumber: config.adminNumber,
        ),

      if (role == 'admin') DashboardScreen(),
      if (role == 'supAdmin')
        SuperDashBoardScreen(
          userData: userData,
          markets: markets,
          announces: announces,
          configuration: config,
        ),

      ProfileScreen(
        userData: userData,
        markets: markets,
        adminNumber: config.adminNumber,
      ),
    ];
  }

  List<PersistentBottomNavBarItem> _buildNavItems(String role) {
    final items = {
      'home': _buildNavItem(Iconsax.home, 'home'),
      'categories': _buildNavItem(Iconsax.category, 'categories'),
      'messaging': _buildNavItem(Iconsax.messages, 'messaging'),
      'basket': _buildNavItem(Iconsax.shopping_cart, 'basket'),
      'dashboard': _buildNavItem(Iconsax.grid_2, 'dashboard'),
      'superdashboard': _buildNavItem(Iconsax.grid_2, 'superdashboard'),
      'my_kasuwa': _buildNavItem(Iconsax.user, 'my_kasuwa'),
    };

    switch (role) {
      case 'supAdmin':
        return [
          items['home']!,
          items['categories']!,
          items['messaging']!,
          items['basket']!,
          items['superdashboard']!,
          items['my_kasuwa']!,
        ];
      case 'admin':
        return [
          items['home']!,
          items['categories']!,
          items['messaging']!,
          items['basket']!,
          items['dashboard']!,
          items['my_kasuwa']!,
        ];
      default:
        return [
          items['home']!,
          items['categories']!,
          items['messaging']!,
          items['basket']!,
          items['my_kasuwa']!,
        ];
    }
  }

  PersistentBottomNavBarItem _buildNavItem(IconData icon, String titleKey) {
    return PersistentBottomNavBarItem(
      icon: Icon(icon),
      title: tr(titleKey),
      activeColorPrimary: cardBackgroundColor,
      activeColorSecondary: cardBackgroundColor,
      inactiveColorPrimary: Colors.grey,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _combinedStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        if (snapshot.hasError) {
          final data = snapshot.data;
          return MaintenanceScreen(
            adminNumber: data?['configuration']?.adminNumber ?? '',
          );
        }

        final data = snapshot.data!;
        final role = data['role'] as String;
        final config = data['configuration'] as Configuration;

        if (config.isInMaintenance && role != 'supAdmin') {
          return MaintenanceScreen(adminNumber: config.adminNumber);
        }

        final items = _buildNavItems(role);
        final screens = _buildScreens(data);

        final safeScreens = List<Widget>.from(screens);
        if (safeScreens.length < items.length) {
          safeScreens.addAll(
            List.generate(
              items.length - safeScreens.length,
              (_) => Container(),
            ),
          );
        }

        if (_controller.index >= items.length) {
          _controller.index = 0;
        }

        return PersistentTabView(
          context,
          controller: _controller,
          screens: safeScreens,
          items: items,
          confineToSafeArea: true,
          navBarHeight: 55,
          margin: const EdgeInsets.only(bottom: 0),
          padding: const EdgeInsets.only(top: 0, bottom: 10),
          navBarStyle: NavBarStyle.simple,
          key: const ValueKey('main_screen'),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class MainScreenController {
  MainScreenController._privateConstructor();
  static final MainScreenController instance =
      MainScreenController._privateConstructor();

  late PersistentTabController controller;

  void changeIndex(int index) {
    controller.index = index;
  }
}
