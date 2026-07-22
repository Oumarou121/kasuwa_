import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Controllers/cacheManager.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:flutter/foundation.dart';

class AnnounceService {
  final CollectionReference<Map<String, dynamic>> announceCollection =
      FirebaseFirestore.instance.collection("announces");
  final StorageService _storage = StorageService();

  static final Map<String, List<Announce>> _announcesCache = {};
  static final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 3);

  Future<Announce> addAnnounce({
    required String ownerId,
    required String title,
    required String description,
    required List<dynamic> imageUrls,
    required double price,
    required String marketId,
    required bool isNegotiable,
    required String state,
    required String category,
    required String status,
    required String statusInfos,
  }) async {
    try {
      final docRef = announceCollection.doc();
      final id = docRef.id;
      List<String> imageUrls0 = [];
      for (int i = 0; i < imageUrls.length; i++) {
        String img = await _storage.uploadAnnounceImage(
          file: imageUrls[i]!,
          marketId: marketId,
          announceId: id,
          name: 'image$i',
        );
        imageUrls0.add(img);
      }

      Announce announce = Announce(
        id: id,
        title: title,
        description: description,
        imageUrls: imageUrls0,
        price: price,
        marketId: marketId,
        createdAt: DateTime.now(),
        isNegotiable: isNegotiable,
        state: state,
        category: category,
        status: status,
        statusInfos: statusInfos,
        views: 0,
      );

      await announceCollection.doc(id).set({
        ...announce.toMap(),
        'ownerId': ownerId,
      });

      _clearCache();

      return announce;
    } catch (e) {
      throw Exception("Failed to add announce: $e");
    }
  }

  Future<void> updateAnnounce(Announce announce) async {
    try {
      await announceCollection.doc(announce.id).update(announce.toMap());
      CacheManager.instance.clearMarketCache(announce.marketId);
      _clearCache();
    } catch (e) {
      throw Exception("Failed to update announce: $e");
    }
  }

  Future<void> updateAnnounceStatus(
    String announceId,
    String status,
    String statusInfos,
  ) async {
    try {
      await announceCollection.doc(announceId).set({
        'status': status,
        'statusInfos': statusInfos,
      }, SetOptions(merge: true));
      _clearCache();
    } catch (e) {
      throw Exception("Failed to update announce: $e");
    }
  }

  Future<void> deleteAnnounce(Announce announce) async {
    try {
      CacheManager.instance.clearMarketCache(announce.marketId);
      for (var imgUrl in announce.imageUrls) {
        await _storage.deleteImageFromMarkets(imgUrl);
      }
      await announceCollection.doc(announce.id).delete();
      _clearCache();
    } catch (e) {
      throw Exception("Failed to delete announce: $e");
    }
  }

  Future<void> deleteAnnouncesByMarketId(String marketId) async {
    try {
      final querySnapshot = await announceCollection
          .where('marketId', isEqualTo: marketId)
          .get();

      final batch = FirebaseFirestore.instance.batch();

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['imageUrls'] != null && data['imageUrls'] is List) {
          List<dynamic> images = data['imageUrls'];
          for (var url in images) {
            await _storage.deleteImageFromMarkets(url);
          }
        }

        batch.delete(doc.reference);
      }

      await batch.commit();
      _clearCache();
    } catch (e) {
      throw Exception("Failed to delete announces for marketId $marketId: $e");
    }
  }

  Stream<List<Announce>> get announces {
    return announceCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      if (snapshot.docs.isEmpty) return [];
      return snapshot.docs
          .map((doc) {
            try {
              return Announce.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Announce>()
          .toList();
    });
  }

  Stream<List<Announce>> getAnnouncesByMarketIdStream(String marketId) {
    return announceCollection
        .where('marketId', isEqualTo: marketId)
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return [];
          return snapshot.docs
              .map((doc) {
                try {
                  return Announce.fromMap(doc.data());
                } catch (e) {
                  debugPrint(
                    'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
                  );
                  return null;
                }
              })
              .whereType<Announce>()
              .toList();
        });
  }

  Future<List<Announce>> getAnnouncesByMarketId(String marketId) async {
    final cacheKey = 'market_$marketId';

    if (_isCacheValid(cacheKey)) {
      return _announcesCache[cacheKey]!;
    }

    try {
      final querySnapshot = await announceCollection
          .where('marketId', isEqualTo: marketId)
          .get(const GetOptions(source: Source.serverAndCache));

      final announces = querySnapshot.docs
          .map((doc) {
            try {
              return Announce.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Announce>()
          .toList();

      _announcesCache[cacheKey] = announces;
      _cacheTimestamps[cacheKey] = DateTime.now();

      return announces;
    } catch (e) {
      throw Exception("Failed to get announces for marketId $marketId: $e");
    }
  }

  Future<void> setAnnouncesStatusByMarketId(
    String ownerId,
    String marketId,
    String status,
    String statusInfos,
  ) async {
    try {
      final querySnapshot = await announceCollection
          .where('marketId', isEqualTo: marketId)
          .get();

      final batch = FirebaseFirestore.instance.batch();

      for (var doc in querySnapshot.docs) {
        batch.update(doc.reference, {
          'status': status,
          'statusInfos': statusInfos,
        });
      }

      await batch.commit();
      _clearCache();
    } catch (e) {
      throw Exception(
        "Failed to set status=$status for marketId $marketId: $e",
      );
    }
  }

  Future<List<Announce>> getRecentAnnounces({int limit = 24}) async {
    try {
      final querySnapshot = await announceCollection
          .where('status', isEqualTo: 'valid')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get(const GetOptions(source: Source.serverAndCache));

      return querySnapshot.docs
          .map((doc) {
            try {
              return Announce.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Announce>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get recent announces: $e");
    }
  }

  Future<List<Announce>> getAnnouncesByCategory(
    String category, {
    int limit = 50,
  }) async {
    final cacheKey = 'category_$category';

    if (_isCacheValid(cacheKey)) {
      return _announcesCache[cacheKey]!;
    }

    try {
      final querySnapshot = await announceCollection
          .where('category', isEqualTo: category)
          .where('status', isEqualTo: 'valid')
          .limit(limit)
          .get(const GetOptions(source: Source.serverAndCache));

      final announces = querySnapshot.docs
          .map((doc) {
            try {
              return Announce.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Announce>()
          .toList();

      _announcesCache[cacheKey] = announces;
      _cacheTimestamps[cacheKey] = DateTime.now();

      return announces;
    } catch (e) {
      throw Exception("Failed to get announces by category: $e");
    }
  }

  Future<List<Announce>> getAnnouncesOnce() async {
    try {
      final querySnapshot = await announceCollection
          .where('status', isEqualTo: 'valid')
          .get(const GetOptions(source: Source.serverAndCache));

      return querySnapshot.docs
          .map((doc) {
            try {
              return Announce.fromMap(doc.data());
            } catch (e) {
              debugPrint(
                'Erreur lors du parsing de Announce (ID: ${doc.id}): $e',
              );
              return null;
            }
          })
          .whereType<Announce>()
          .toList();
    } catch (e) {
      throw Exception("Failed to get announces: $e");
    }
  }

  bool _isCacheValid(String key) {
    if (!_cacheTimestamps.containsKey(key)) return false;
    final timestamp = _cacheTimestamps[key]!;
    return DateTime.now().difference(timestamp) < _cacheDuration;
  }

  static void _clearCache() {
    _announcesCache.clear();
    _cacheTimestamps.clear();
  }

  static void clearCache() {
    _announcesCache.clear();
    _cacheTimestamps.clear();
  }

  static void clearCacheForMarket(String marketId) {
    final cacheKey = 'market_$marketId';
    _announcesCache.remove(cacheKey);
    _cacheTimestamps.remove(cacheKey);
  }

  Future<List<Announce>> getAnnouncesLimited(int limit) async {
    try {
      final snapshot = await announceCollection
          .where('status', isEqualTo: 'valid')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs.map((doc) => Announce.fromMap(doc.data())).toList();
    } catch (e) {
      debugPrint('❌ getAnnouncesLimited: $e');
      return [];
    }
  }
}
