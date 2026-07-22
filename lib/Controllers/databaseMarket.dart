import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Controllers/cacheManager.dart';
import 'package:kasuwa/Controllers/databaseAnnounce.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/review.dart';
import 'package:flutter/foundation.dart';

class MarketService {
  final CollectionReference<Map<String, dynamic>> marketCollection =
      FirebaseFirestore.instance.collection("markets");

  final StorageService _storage = StorageService();

  static final Map<String, Market> _marketCache = {};
  static final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  Future<String> createMarket({
    required String ownerId,
    required String marketName,
    required String phoneNumber,
    required String localization,
    required String category,
    required String description,
    required dynamic logo,
    required dynamic previewImage,
  }) async {
    try {
      final docRef = marketCollection.doc();
      final id = docRef.id;
      String previewImage0 = "";
      String logo0 = "";

      if (logo != null) {
        logo0 = await _storage.uploadMarketImage(
          file: logo,
          marketId: id,
          type: "logo",
        );
      }

      if (previewImage != null) {
        previewImage0 = await _storage.uploadMarketImage(
          file: previewImage,
          marketId: id,
          type: "previewImage",
        );
      }

      await docRef.set({
        'id': id,
        'ownerId': ownerId,
        'name': marketName,
        'description': description,
        'localization': localization,
        'phoneNumber': phoneNumber,
        'category': category,
        'logo': logo0,
        'previewImage': previewImage0,
        'status': "pending",
        'statusInfos': "",
        'createdAt': DateTime.now().toIso8601String(),
        'reviews': [],
        'views': 0,
        'seeStats': "expired",
        'seeStatsDate': DateTime.now().toIso8601String(),
      });

      _marketCache.remove(id);
      return id;
    } catch (e) {
      throw Exception("Failed to create market: $e");
    }
  }

  Future<void> updateMarket(Market market) async {
    try {
      await marketCollection.doc(market.id).update(market.toMap());
      CacheManager.instance.clearMarketCache(market.id);
      _marketCache.remove(market.id);
    } catch (e) {
      throw Exception("Failed to update market: $e");
    }
  }

  Future<void> updateDataOfValueInMarket(
    String ownerId,
    String uid,
    String name,
    var value,
  ) async {
    try {
      await marketCollection.doc(uid).update({name: value});
      _marketCache.remove(uid);
    } catch (e) {
      throw Exception("Failed to update data: $e");
    }
  }

  Future<void> updateMultipleFields(
    String marketId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await marketCollection.doc(marketId).update(updates);
      _marketCache.remove(marketId);
    } catch (e) {
      throw Exception("Failed to update multiple fields: $e");
    }
  }

  Future<void> addReview(String marketId, Review review) async {
    try {
      await marketCollection.doc(marketId).update({
        'reviews': FieldValue.arrayUnion([review.toMap()]),
      });
      _marketCache.remove(marketId);
    } catch (e) {
      throw Exception("Failed to update market: $e");
    }
  }

  // Future<void> incrementViews(String marketId) async {
  //   try {
  //     await marketCollection.doc(marketId).update({
  //       'views': FieldValue.increment(1),
  //     });
  //     _marketCache.remove(marketId);
  //   } catch (e) {
  //     throw Exception("Failed to increment views: $e");
  //   }
  // }

  Future<void> deleteReview(String marketId, Review review) async {
    try {
      await marketCollection.doc(marketId).update({
        'reviews': FieldValue.arrayRemove([review.toMap()]),
      });
      _marketCache.remove(marketId);
    } catch (e) {
      throw Exception("Failed to delete review: $e");
    }
  }

  Future<void> deleteMarket(Market market) async {
    try {
      CacheManager.instance.clearMarketCache(market.id);
      await AnnounceService().deleteAnnouncesByMarketId(market.id);

      if (market.logo.isNotEmpty) {
        await _storage.deleteImageFromMarkets(market.logo);
      }

      if (market.previewImage.isNotEmpty) {
        await _storage.deleteImageFromMarkets(market.previewImage);
      }

      await marketCollection.doc(market.id).delete();
      _marketCache.remove(market.id);
    } catch (e) {
      throw Exception("Failed to delete market: $e");
    }
  }

  Stream<List<Market>> get markets {
    return marketCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      if (snapshot.docs.isEmpty) return [];
      return snapshot.docs
          .map((doc) {
            try {
              return Market.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Market>()
          .toList();
    });
  }

  Stream<List<Market>> getValidMarketsStream() {
    return marketCollection
        .where('status', whereIn: ['valid', 'pending'])
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return [];
          return snapshot.docs
              .map((doc) {
                try {
                  return Market.fromMap(doc.data());
                } catch (e) {
                  debugPrint(
                    'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
                  );
                  return null;
                }
              })
              .whereType<Market>()
              .toList();
        });
  }

  Future<Market> getMyMarket(String marketId) async {
    if (_isCacheValid(marketId)) {
      return _marketCache[marketId]!;
    }

    try {
      final doc = await marketCollection
          .doc(marketId)
          .get(const GetOptions(source: Source.serverAndCache));

      if (!doc.exists) {
        throw Exception("Market not found");
      }

      final market = Market.fromMap(doc.data()!);
      _marketCache[marketId] = market;
      _cacheTimestamps[marketId] = DateTime.now();

      return market;
    } catch (e) {
      throw Exception("Failed to get market: $e");
    }
  }

  Future<List<Market>> getAllMarkets({int? limit}) async {
    try {
      Query<Map<String, dynamic>> query = marketCollection;

      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get(
        const GetOptions(source: Source.serverAndCache),
      );

      return querySnapshot.docs
          .map((doc) {
            try {
              return Market.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Market>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get all markets: $e");
    }
  }

  Future<List<Market>> getMarketsByCategory(
    String category, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await marketCollection
          .where('category', isEqualTo: category)
          .where('status', isEqualTo: 'valid')
          .limit(limit)
          .get(const GetOptions(source: Source.serverAndCache));

      return querySnapshot.docs
          .map((doc) {
            try {
              return Market.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Market>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get markets by category: $e");
    }
  }

  Future<List<Market>> getMarketsByLocalization(
    String localization, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await marketCollection
          .where('localization', isEqualTo: localization)
          .where('status', isEqualTo: 'valid')
          .limit(limit)
          .get(const GetOptions(source: Source.serverAndCache));

      return querySnapshot.docs
          .map((doc) {
            try {
              return Market.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Market>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get markets by localization: $e");
    }
  }

  Future<List<Market>> getMarketsOnce() async {
    try {
      final querySnapshot = await marketCollection.get(
        const GetOptions(source: Source.serverAndCache),
      );

      return querySnapshot.docs
          .map((doc) {
            try {
              return Market.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Market (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Market>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get markets: $e");
    }
  }

  bool _isCacheValid(String marketId) {
    if (!_cacheTimestamps.containsKey(marketId)) return false;
    final timestamp = _cacheTimestamps[marketId]!;
    return DateTime.now().difference(timestamp) < _cacheDuration;
  }

  static void clearCache() {
    _marketCache.clear();
    _cacheTimestamps.clear();
  }

  static void clearCacheForMarket(String marketId) {
    _marketCache.remove(marketId);
    _cacheTimestamps.remove(marketId);
  }

  Future<List<Market>> getMarketsLimited(int limit) async {
    try {
      final snapshot = await marketCollection
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs.map((doc) => Market.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint('❌ getMarketsLimited: $e');
      return [];
    }
  }
}
