import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Controllers/authentication.dart';
import 'package:kasuwa/Controllers/cacheManager.dart';
import 'package:kasuwa/Controllers/databaseMarket.dart';
import 'package:kasuwa/Controllers/storage.dart';
import 'package:kasuwa/Models/favorite.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Models/userSettings.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseService {
  final String uid;

  DatabaseService(this.uid);

  final CollectionReference<Map<String, dynamic>> userCollection =
      FirebaseFirestore.instance.collection("users");
  final StorageService _storage = StorageService();
  final storage = const FlutterSecureStorage();

  static final Map<String, AppUserData> _userCache = {};
  static final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  Future<void> saveUser({
    required String name,
    required String email,
    required String phoneNumber,
    required String marketPhoneNumber,
    required String role,
    required String marketName,
    required String description,
    required String localization,
    required List<dynamic> ids,
    required dynamic logo,
    required dynamic previewImage,
    required String category,
    required String fcmToken,
  }) async {
    String profileUrl = "";
    if (ids[0] != null) {
      profileUrl = await _storage.uploadIdsImage(
        file: ids[0]!,
        uid: uid,
        type: "profileImage",
      );
    }

    List<String> idsUrls = List.filled(3, "");
    if (role == "vendor") {
      if (ids[1] != null) {
        idsUrls[0] = await _storage.uploadIdsImage(
          file: ids[1]!,
          uid: uid,
          type: "vendorPhoto",
        );
      }

      if (ids[2] != null) {
        idsUrls[1] = await _storage.uploadIdsImage(
          file: ids[2]!,
          uid: uid,
          type: "idCardFront",
        );
      }
      if (ids[3] != null) {
        idsUrls[2] = await _storage.uploadIdsImage(
          file: ids[3]!,
          uid: uid,
          type: "idCardBack",
        );
      }
    }

    UserSettings userSettings = UserSettings(
      profileUrl: profileUrl,
      allowBiometric: false,
      allowNotification: true,
      isOver18: false,
      localization: "Niamey",
      language: "fr",
      theme: "dark",
      role: role,
      status: "pending",
      reason: "",
      lastLogin: DateTime.now(),
    );

    Favorite favorite = Favorite(announces: [], markets: []);

    String marketId = "";

    if (role == "vendor") {
      marketId = await MarketService().createMarket(
        ownerId: uid,
        marketName: capitalizeEachWord(marketName),
        localization: localization,
        description: description,
        logo: logo,
        previewImage: previewImage,
        category: category,
        phoneNumber: marketPhoneNumber,
      );
    }

    try {
      await userCollection.doc(uid).set({
        'name': capitalizeEachWord(name),
        'email': email,
        'phoneNumber': phoneNumber,
        'marketId': marketId,
        'ids': idsUrls,
        'fcmToken': fcmToken,
        'previewMarketId': '',
        'isActive': true,
        'settings': userSettings.toMap(),
        'favorite': favorite.toMap(),
        'createdAt': DateTime.now().toIso8601String(),
      });

      _userCache.remove(uid);
      _cacheTimestamps.remove(uid);
    } catch (e) {
      throw Exception("Failed to save user: $e");
    }
  }

  Future<void> updateMultipleFields(Map<String, dynamic> updates) async {
    try {
      await userCollection.doc(uid).update(updates);
      _userCache.remove(uid);
      _cacheTimestamps.remove(uid);
      CacheManager.instance.clearUserCache(uid);
    } catch (e) {
      throw Exception("Failed to update multiple fields: $e");
    }
  }

  Future<void> updateDataOfValue(String name, var value) async {
    try {
      await userCollection.doc(uid).update({name: value});
      _userCache.remove(uid);
      _cacheTimestamps.remove(uid);
    } catch (e) {
      throw Exception("Failed to update data: $e");
    }
  }

  Future<void> updateUserSetting(String name, dynamic value) async {
    try {
      await userCollection.doc(uid).update({'settings.$name': value});
      _userCache.remove(uid);
      _cacheTimestamps.remove(uid);
    } catch (e) {
      throw Exception("Failed to update setting '$name': $e");
    }
  }

  Future<dynamic> getUserSetting(String key) async {
    try {
      if (_isCacheValid(uid)) {
        final cachedUser = _userCache[uid];
        if (cachedUser != null) {
          return _getSettingFromUserData(cachedUser, key);
        }
      }

      final docSnapshot = await userCollection.doc(uid).get();

      if (!docSnapshot.exists) {
        throw Exception("User not found");
      }

      final data = docSnapshot.data();
      if (data == null || data['settings'] == null) {
        throw Exception("Settings not found");
      }

      _userCache[uid] = _userFromSnapshot(docSnapshot);
      _cacheTimestamps[uid] = DateTime.now();

      return data['settings'][key];
    } catch (e) {
      throw Exception("Failed to get setting '$key': $e");
    }
  }

  dynamic _getSettingFromUserData(AppUserData user, String key) {
    final settingsMap = user.userSettings.toMap();
    return settingsMap[key];
  }

  bool _isCacheValid(String uid) {
    if (!_cacheTimestamps.containsKey(uid)) return false;
    final timestamp = _cacheTimestamps[uid]!;
    return DateTime.now().difference(timestamp) < _cacheDuration;
  }

  AppUserData _userFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    var data = snapshot.data();
    if (data == null) throw Exception("User not found");
    return AppUserData(
      uid: snapshot.id,
      name: data['name'] ?? 'Unknown',
      email: data['email'] ?? 'Unknown',
      phoneNumber: data['phoneNumber'] ?? 'Unknown',
      marketId: data['marketId'] ?? 'Unknown',
      fcmToken: data['fcmToken'] ?? 'Unknown',
      ids: data['ids'] != null
          ? List<String>.from(data['ids'].map((e) => e.toString()))
          : [],
      previewMarketId: data['previewMarketId'] ?? '',
      isActive: data['isActive'] ?? true,
      userSettings: UserSettings.fromMap(data['settings']),
      favorite: Favorite.fromMap(data['favorite']),
      createdAt: DateTime.parse(data['createdAt']),
    );
  }

  Stream<AppUserData> get user {
    return userCollection
        .doc(uid)
        .snapshots(includeMetadataChanges: false)
        .map(_userFromSnapshot);
  }

  List<AppUserData> _userListFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs.map((doc) {
      return _userFromSnapshot(doc);
    }).toList();
  }

  Future<AppUserData> getUserData() async {
    if (_isCacheValid(uid)) {
      final cached = _userCache[uid];
      if (cached != null) return cached;
    }

    final querySnapshot = await userCollection.doc(uid).get();
    final userData = _userFromSnapshot(querySnapshot);

    _userCache[uid] = userData;
    _cacheTimestamps[uid] = DateTime.now();

    return userData;
  }

  Stream<List<AppUserData>> get users {
    return userCollection
        .snapshots(includeMetadataChanges: false)
        .map(_userListFromSnapshot);
  }

  Future<void> deleteUser({required String password}) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: password,
        );

        await user.reauthenticateWithCredential(credential);
        final userDoc = await userCollection.doc(uid).get();

        if (!userDoc.exists) {
          throw Exception("User not found");
        }

        final data = userDoc.data();
        if (data == null) throw Exception("No data found");

        final batch = FirebaseFirestore.instance.batch();

        if (data['ids'] != null && data['ids'] is List) {
          for (var url in List<String>.from(data['ids'])) {
            if (url.isNotEmpty) {
              await _storage.deleteImageFromUsers(url);
            }
          }
        }

        final settings = data['settings'];
        if (settings != null &&
            settings is Map<String, dynamic> &&
            settings['profileUrl'] != null &&
            settings['profileUrl'].toString().isNotEmpty) {
          await _storage.deleteImageFromUsers(settings['profileUrl']);
        }

        final marketId = data['marketId'];
        if (marketId != null && marketId.toString().isNotEmpty) {
          final MarketService marketService = MarketService();
          final marketDoc = await FirebaseFirestore.instance
              .collection("markets")
              .doc(marketId)
              .get();

          if (marketDoc.exists) {
            final marketData = marketDoc.data();
            if (marketData != null) {
              final market = Market.fromMap(marketData);
              await marketService.deleteMarket(market);
            }
          }
        }

        batch.delete(userCollection.doc(uid));
        await batch.commit();

        CacheManager.instance.clearUserCache(uid);
        await user.delete();
        await storage.delete(key: 'email');
        await storage.delete(key: 'password');

        final AuthenticationService auth = AuthenticationService();
        await auth.signOut();

        _userCache.remove(uid);
        _cacheTimestamps.remove(uid);
      }
    } catch (e) {
      throw Exception("Failed to delete user: $e");
    }
  }

  Future<void> addMarketInFavorite(String marketId) async {
    try {
      await userCollection.doc(uid).update({
        'favorite.markets': FieldValue.arrayUnion([marketId]),
      });
      _userCache.remove(uid);
    } catch (e) {
      throw Exception("Failed to add market to favorites: $e");
    }
  }

  Future<void> addAnnounceInFavorite(String announceId) async {
    try {
      await userCollection.doc(uid).update({
        'favorite.announces': FieldValue.arrayUnion([announceId]),
      });
      _userCache.remove(uid);
    } catch (e) {
      throw Exception("Failed to add announce to favorites: $e");
    }
  }

  Future<void> removeMarketInFavorite(String marketId) async {
    try {
      await userCollection.doc(uid).update({
        'favorite.markets': FieldValue.arrayRemove([marketId]),
      });
      _userCache.remove(uid);
    } catch (e) {
      throw Exception("Failed to remove market from favorites: $e");
    }
  }

  Future<void> removeAnnounceInFavorite(String announceId) async {
    try {
      await userCollection.doc(uid).update({
        'favorite.announces': FieldValue.arrayRemove([announceId]),
      });
      _userCache.remove(uid);
    } catch (e) {
      throw Exception("Failed to remove announce from favorites: $e");
    }
  }

  static void clearCache() {
    _userCache.clear();
    _cacheTimestamps.clear();
  }
}

String capitalizeEachWord(String input) {
  return input
      .split(' ')
      .map(
        (word) => word.isNotEmpty
            ? word[0].toUpperCase() + word.substring(1).toLowerCase()
            : '',
      )
      .join(' ');
}
