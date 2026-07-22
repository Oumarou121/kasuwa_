import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/databaseChat.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';

class CacheManager {
  CacheManager._privateConstructor();
  static final CacheManager instance = CacheManager._privateConstructor();

  // Statistiques de cache (ajoutées pour tracking)
  final Map<String, int> _cacheStats = {
    'database': 0,
    'announces': 0,
    'markets': 0,
    'chats': 0,
    'admin': 0,
    'banners': 0,
  };

  /// 🟢 NETTOYAGE COMPLET - Utilisez après logout
  void clearAllCaches() {
    DatabaseService.clearCache();
    AdminService.clearAdminTokensCache();
    AnnounceService.clearCache();
    MarketService.clearCache();
    ChatService.clearCache();

    _resetStats();
    print('✅ Tous les caches ont été nettoyés');
  }

  /// 👤 LOGOUT UTILISATEUR - Nettoyez lors de signOut
  void clearUserCache(String uid) {
    DatabaseService.clearCache();
    ChatService.clearCache();
    _updateStat('database', 0);
    _updateStat('chats', 0);
    print('✅ Cache utilisateur nettoyé pour: $uid');
  }

  /// 🛍️ APRÈS MODIF MARKET - Nettoyez après update/delete market
  void clearMarketCache(String marketId) {
    MarketService.clearCacheForMarket(marketId);
    AnnounceService.clearCacheForMarket(marketId);
    print('✅ Cache market nettoyé pour: $marketId');
  }

  /// ⚙️ ADMIN ONLY - Nettoyez après modération
  void clearAdminCache() {
    AdminService.clearAdminTokensCache();
    _updateStat('admin', 0);
    print('✅ Cache admin nettoyé');
  }

  /// 💾 Nettoyage sélectif (moins agressif)
  void clearDataCachesOnly() {
    DatabaseService.clearCache();
    AnnounceService.clearCache();
    MarketService.clearCache();
    ChatService.clearCache();
    print('✅ Caches de données nettoyés');
  }

  void _updateStat(String key, int value) {
    _cacheStats[key] = value;
  }

  void _resetStats() {
    _cacheStats.forEach((key, _) => _cacheStats[key] = 0);
  }

  void printCacheStats() {
    print('╔═══════════════════════════════════╗');
    print('║   STATISTIQUES DES CACHES         ║');
    print('╠═══════════════════════════════════╣');
    _cacheStats.forEach((key, value) {
      print('║ $key: ${value > 0 ? '✅ Actif' : '⬜ Vide'}'.padRight(33) + '║');
    });
    print('╚═══════════════════════════════════╝');
  }
}

// ════════════════════════════════════════════════════════════════
// 📍 GUIDE D'UTILISATION - OÙ APPELER LE CACHEMANAGER
// ════════════════════════════════════════════════════════════════

/*
┌─────────────────────────────────────────────────────────────────┐
│ 1️⃣ AUTHENTICATION (authentication.dart)                          │
└─────────────────────────────────────────────────────────────────┘

❌ LOGOUT:
  Future<void> signOut() async {
    try {
      CacheManager.instance.clearUserCache(getCurrentUserId() ?? '');
      return await _auth.signOut();
    } catch (exception) {
      debugPrint(exception.toString());
    }
  }

❌ DELETE ACCOUNT:
  Future<void> deleteAccountWithData(String password) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // ... [code existant] ...
        await storage.write(key: 'allowBiometric', value: "false");
        CacheManager.instance.clearAllCaches(); // ← Ajoutez ceci
        debugPrint("Compte et données supprimés.");
      }
    }
  }

┌─────────────────────────────────────────────────────────────────┐
│ 2️⃣ DATABASE SERVICE (database.dart)                             │
└─────────────────────────────────────────────────────────────────┘

✏️ UPDATE USER:
  Future<void> updateMultipleFields(Map<String, dynamic> updates) async {
    try {
      await userCollection.doc(uid).update(updates);
      CacheManager.instance.clearUserCache(uid); // ← Ajoutez
    } catch (e) {
      throw Exception("Failed to update multiple fields: $e");
    }
  }

🗑️ DELETE USER:
  Future<void> deleteUser({required String password}) async {
    try {
      // ... [code existant] ...
      CacheManager.instance.clearUserCache(uid); // ← Avant suppression
      await user.delete();
    }
  }

┌─────────────────────────────────────────────────────────────────┐
│ 3️⃣ MARKET SERVICE (databaseMarket.dart)                         │
└─────────────────────────────────────────────────────────────────┘

✏️ UPDATE MARKET:
  Future<void> updateMarket(Market market) async {
    try {
      await marketCollection.doc(market.id).update(market.toMap());
      CacheManager.instance.clearMarketCache(market.id); // ← Ajoutez
    }
  }

🗑️ DELETE MARKET:
  Future<void> deleteMarket(Market market) async {
    try {
      CacheManager.instance.clearMarketCache(market.id); // ← Avant suppression
      // ... [code existant] ...
    }
  }

┌─────────────────────────────────────────────────────────────────┐
│ 4️⃣ ANNOUNCE SERVICE (databaseAnnounce.dart)                     │
└─────────────────────────────────────────────────────────────────┘

✏️ UPDATE/DELETE ANNOUNCE:
  Future<void> updateAnnounce(Announce announce) async {
    try {
      await announceCollection.doc(announce.id).update(announce.toMap());
      CacheManager.instance.clearMarketCache(announce.marketId); // ← Important
    }
  }

  Future<void> deleteAnnounce(Announce announce) async {
    try {
      CacheManager.instance.clearMarketCache(announce.marketId);
      // ... [code existant] ...
    }
  }

┌─────────────────────────────────────────────────────────────────┐
│ 5️⃣ ADMIN SERVICE (databaseAdmin.dart)                           │
└─────────────────────────────────────────────────────────────────┘

✏️ APPROVE/REJECT/DISABLE USER:
  Future<void> approveUser(AppUserData userData) async {
    await _updateUserAndMarket(
      userData: userData,
      userStatus: "check",
      // ... [code existant] ...
    );
    CacheManager.instance.clearAdminCache(); // ← Ajoutez
  }

  Future<void> disableUser(AppUserData userData) async {
    try {
      // ... [code existant] ...
      CacheManager.instance.clearAdminCache(); // ← Ajoutez
    }
  }

┌─────────────────────────────────────────────────────────────────┐
│ 6️⃣ CHAT SERVICE (databaseChat.dart)                             │
└─────────────────────────────────────────────────────────────────┘

💬 SEND MESSAGE/DELETE:
  Future<void> sendMessage({
    required String myUid,
    required String otherUid,
    required Message message,
  }) async {
    final chatId = await createChatIfNotExists(myUid, otherUid);
    // ... [code existant] ...
    // ChatService gère déjà son cache avec clearChatCache(chatId)
  }

┌─────────────────────────────────────────────────────────────────┐
│ 7️⃣ BANNER SERVICE (databaseBanner.dart)                         │
└─────────────────────────────────────────────────────────────────┘

✏️ UPDATE/DELETE BANNER:
  Future<void> updateBanner({...}) async {
    // ... [code existant] ...
    CacheManager.instance.clearBannerCache(); // ← Ajoutez
  }

  Future<void> deleteBanner(String bannerId) async {
    // ... [code existant] ...
    CacheManager.instance.clearBannerCache(); // ← Ajoutez
  }

┌─────────────────────────────────────────────────────────────────┐
│ 8️⃣ DANS VOS WIDGETS/PAGES                                       │
└─────────────────────────────────────────────────────────────────┘

🔍 DEBUG - Afficher les stats:
  void _showCacheStats() {
    CacheManager.instance.printCacheStats();
  }

🧹 MANUEL - Nettoyage manuel si besoin:
  ElevatedButton(
    onPressed: () {
      CacheManager.instance.clearAllCaches();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cache vidé')),
      );
    },
    child: Text('Vider le Cache'),
  )

┌─────────────────────────────────────────────────────────────────┐
│ RÉSUMÉ DES APPELS                                               │
└─────────────────────────────────────────────────────────────────┘

ACTION                          → APPEL
─────────────────────────────────────────────────────────────────
Utilisateur logout              → clearUserCache(uid)
Suppression compte              → clearAllCaches()
Update/Delete Market            → clearMarketCache(marketId)
Update/Delete Announce          → clearMarketCache(marketId)
Admin modère utilisateur         → clearAdminCache()
Update/Delete Bannière          → clearBannerCache()
Besoin mémoire (optionnel)      → clearDataCachesOnly()
Debug/Stats                     → printCacheStats()

*/
