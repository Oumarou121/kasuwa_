import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:kasuwa/Controllers/checkUpdate.dart';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/appInitializer.dart';
import 'package:provider/provider.dart';
import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/theme_provider.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/SlideTransitionBanner.dart';
import 'package:kasuwa/Views/components/foregroundNotification.dart';
import 'package:kasuwa/Views/components/marketDetailScreen.dart';
import 'package:kasuwa/Views/components/noFoundScreen.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:kasuwa/Views/mainScreen.dart';

class ItemsNumber with ChangeNotifier {
  int _count = 0;
  int get count => _count;

  void increment() {
    _count++;
    notifyListeners();
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> navigatorKey = Get.key;
  OverlayEntry? _notificationOverlay;
  late final AppLinks _appLinks;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationStream().stream.listen(_showForegroundNotification);
    });

    _appLinks = AppLinks();
    _appLinks.uriLinkStream.listen(
      (uri) => _handleDeepLink(uri),
      onError: (err) => debugPrint("Erreur deep link : $err"),
    );
  }

  void _handleDeepLink(Uri uri) {
    debugPrint("Lien reçu : $uri");

    if (uri.scheme == "myapp") {
      if (uri.host == "market") {
        final marketId = uri.queryParameters['id'];
        if (marketId != null) _openMarketDetail(marketId);
      } else if (uri.host == "announce") {
        final announceId = uri.queryParameters['id'];
        if (announceId != null) _openProductScreen(announceId);
      }
    } else if (uri.scheme.startsWith("http")) {
      if (uri.pathSegments.isNotEmpty) {
        final firstSegment = uri.pathSegments[0];
        final id = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
        if (firstSegment == "market" && id != null) _openMarketDetail(id);
        if (firstSegment == "announce" && id != null) _openProductScreen(id);
      }
    }
  }

  Future<void> _openMarketDetail(String marketId) async {
    final markets = await MarketService().getMarketsOnce();
    final announces = await AnnounceService().getAnnouncesOnce();

    Market? market;
    try {
      market = markets.firstWhere((m) => m.id == marketId);
    } catch (_) {
      market = null;
    }

    if (market == null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => const NotFoundScreen(keyMessage: "shop_no_found"),
        ),
      );
      return;
    }

    if (!(market.status == "valid" || market.status == "pending")) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => const NotFoundScreen(keyMessage: "shop_unavailable"),
        ),
      );
      return;
    }

    List<Announce> products = market.status == "pending"
        ? []
        : announces
              .where((a) => a.marketId == marketId && a.status == "valid")
              .toList();

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => MarketDetailScreen(
          market: market!,
          products: products,
          allAnnounces: announces,
          allMarkets: markets,
          userData: null,
          index: 0,
        ),
      ),
    );
  }

  Future<void> _openProductScreen(String announceId) async {
    final announces = await AnnounceService().getAnnouncesOnce();
    final markets = await MarketService().getMarketsOnce();
    Announce? announce;
    try {
      announce = announces.firstWhere((a) => a.id == announceId);
    } catch (_) {
      announce = null;
    }

    if (announce == null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => const NotFoundScreen(keyMessage: "announce_no_found"),
        ),
      );
      return;
    }

    Market? market;
    try {
      market = markets.firstWhere((m) => m.id == announce!.marketId);
    } catch (_) {
      market = null;
    }

    if (market == null ||
        !(market.status == "valid" || market.status == "pending") ||
        market.status == "pending" ||
        announce.status != "valid") {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) =>
              const NotFoundScreen(keyMessage: "announce_unavailable"),
        ),
      );
      return;
    }

    final related = announces
        .where(
          (a) =>
              a.marketId == announce!.marketId &&
              a.id != announceId &&
              a.status == "valid",
        )
        .toList();

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => ProductScreen(
          announce: announce!,
          allAnnounces: announces,
          relatedProducts: related,
          market: market!,
          userData: null,
        ),
      ),
    );
  }

  void _showForegroundNotification(RemoteMessage message) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) {
      Future.delayed(
        const Duration(milliseconds: 500),
        () => _showForegroundNotification(message),
      );
      return;
    }

    _notificationOverlay?.remove();

    _notificationOverlay = OverlayEntry(
      builder: (context) {
        final double topPadding = MediaQuery.of(context).padding.top;

        return Positioned(
          top: topPadding + 10,
          left: 8,
          right: 8,
          child: SlideTransitionBanner(
            child: ForegroundNotification(
              title: message.notification?.title ?? '',
              body: message.notification?.body ?? '',
              type: message.data['type'] ?? 'no type',
              entry: _notificationOverlay,
            ),
          ),
        );
      },
    );

    overlay.insert(_notificationOverlay!);

    Future.delayed(const Duration(seconds: 5), () {
      _notificationOverlay?.remove();
      _notificationOverlay = null;
    });
  }

  @override
  void dispose() {
    _notificationOverlay?.remove();
    super.dispose();
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFFFFF),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF77CAF2),
        onPrimary: Colors.white,
        surface: Color(0xFF0C1E2C),
        onSurface: Colors.white,
        error: Colors.red,
        onError: Colors.white,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white),
        titleLarge: TextStyle(color: Colors.white),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFFFFF),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF77CAF2),
        onPrimary: Colors.white,
        surface: Color(0xFF0C1E2C),
        onSurface: Colors.white,
        error: Colors.red,
        onError: Colors.white,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white),
        titleLarge: TextStyle(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ItemsNumber()),
        StreamProvider<AppUser?>.value(
          value: AuthenticationService().user,
          initialData: null,
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: 'Marché Express',
            debugShowCheckedModeBanner: false,
            theme: _buildLightTheme(),
            darkTheme: _buildDarkTheme(),
            themeMode: themeProvider.themeMode,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: AppWithForceUpdate(child: const MainScreen(initialIndex: 0)),
          );
        },
      ),
    );
  }
}
