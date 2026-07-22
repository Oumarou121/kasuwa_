import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:kasuwa/Controllers/cacheManager.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:flutter/foundation.dart';

class AdminService {
  final CollectionReference<Map<String, dynamic>> userCollection =
      FirebaseFirestore.instance.collection("users");
  final CollectionReference<Map<String, dynamic>> appUserCollection =
      FirebaseFirestore.instance.collection("app_users");
  final NotificationService _notify = NotificationService();
  final functions = FirebaseFunctions.instance;

  static List<String>? _cachedAdminTokens;
  static DateTime? _adminTokensCacheTime;
  static const Duration _adminTokensCacheDuration = Duration(minutes: 10);

  Future<AppUserData?> getSupAdmin() async {
    try {
      final querySnapshot = await userCollection
          .where('settings.role', isEqualTo: 'supAdmin')
          .limit(1)
          .get(const GetOptions(source: Source.serverAndCache));

      if (querySnapshot.docs.isEmpty) return null;

      return AppUserData.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      debugPrint('Erreur lors de la récupération des admins: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getAdminList() async {
    try {
      final querySnapshot = await userCollection
          .where('settings.role', isEqualTo: 'admin')
          .get(const GetOptions(source: Source.serverAndCache));

      List<Map<String, dynamic>> admins = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['fcmToken'] != null) {
          admins.add({
            'uid': doc.id,
            'name': data['name'] ?? '',
            'email': data['email'] ?? '',
            'fcmToken': data['fcmToken'],
          });
        }
      }

      return admins;
    } catch (e) {
      debugPrint('Erreur lors de la récupération des admins: $e');
      return [];
    }
  }

  Future<List<String>> getAdminTokens() async {
    try {
      if (_cachedAdminTokens != null &&
          _adminTokensCacheTime != null &&
          DateTime.now().difference(_adminTokensCacheTime!) <
              _adminTokensCacheDuration) {
        return _cachedAdminTokens!;
      }

      final querySnapshot = await userCollection
          .where('settings.role', isEqualTo: 'admin')
          .get(const GetOptions(source: Source.serverAndCache));

      List<String> tokens = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['fcmToken'] != null) {
          tokens.add(data['fcmToken']);
        }
      }

      _cachedAdminTokens = tokens;
      _adminTokensCacheTime = DateTime.now();

      return tokens;
    } catch (e) {
      debugPrint('Erreur lors de la récupération des tokens admin: $e');
      return _cachedAdminTokens ?? [];
    }
  }

  Stream<List<AppUserData>> getVendorsStream() {
    return userCollection
        .where('settings.role', isEqualTo: 'vendor')
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AppUserData.fromFirestore(doc))
              .toList();
        });
  }

  Stream<List<AppUserData>> getUsersStream() {
    return userCollection
        .where('settings.role', isNotEqualTo: 'supAdmin')
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AppUserData.fromFirestore(doc))
              .toList();
        });
  }

  Future<void> updateUserStatus(
    AppUserData userData,
    String field,
    String value,
  ) async {
    try {
      await userCollection.doc(userData.uid).update({'settings.$field': value});
    } catch (e) {
      throw Exception("Failed to update $field: $e");
    }
  }

  Future<void> _updateUserAndMarket({
    required AppUserData userData,
    String? userStatus,
    String? userReason,
    required String marketStatus,
    required String marketInfos,
    required String announceStatus,
    required String announceReason,
    required String notificationTitle,
    required String notificationMessage,
    bool isFormUser = false,
  }) async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      final userUpdates = <String, dynamic>{};
      if (userStatus != null) {
        userUpdates['settings.status'] = userStatus;
      }
      if (userReason != null) {
        userUpdates['settings.reason'] = userReason;
      }

      if (userUpdates.isNotEmpty) {
        batch.update(userCollection.doc(userData.uid), userUpdates);
      }

      if (userData.marketId.isNotEmpty) {
        final marketRef = FirebaseFirestore.instance
            .collection("markets")
            .doc(userData.marketId);

        batch.update(marketRef, {
          'status': marketStatus,
          'statusInfos': marketInfos,
        });

        final announcesSnapshot = await FirebaseFirestore.instance
            .collection("announces")
            .where('marketId', isEqualTo: userData.marketId)
            .get();

        for (var doc in announcesSnapshot.docs) {
          batch.update(doc.reference, {
            'status': announceStatus,
            'statusInfos': announceReason,
          });
        }
      }

      await batch.commit();

      if (isFormUser) {
        List<String> tokens = await getAdminTokens();
        await _notify.sendNotification(
          type: "admin",
          tokens: tokens,
          title: "Nouvelle vérification de documents",
          message:
              "Un vendeur vient de renvoyer ses documents pour validation. Merci de procéder à la vérification.",
        );
      } else {
        if (userData.userSettings.allowNotification) {
          await _notify.sendNotification(
            type: "user",
            tokens: [userData.fcmToken],
            title: notificationTitle,
            message: notificationMessage,
          );
        }
      }
    } catch (e) {
      throw Exception("Failed to update user/market status: $e");
    }
  }

  Future<void> pendingUser(
    AppUserData userData, {
    bool isFormUser = false,
  }) async {
    await _updateUserAndMarket(
      userData: userData,
      userStatus: "pending",
      userReason: "",
      marketStatus: "pending",
      marketInfos: "",
      announceStatus: "pending",
      announceReason: "",
      notificationTitle: "Statut de votre compte",
      notificationMessage: "Votre compte a été mis en cours d'examen !",
      isFormUser: isFormUser,
    );
  }

  Future<void> approveUser(AppUserData userData) async {
    await _updateUserAndMarket(
      userData: userData,
      userStatus: "check",
      userReason: "",
      marketStatus: "valid",
      marketInfos: "",
      announceStatus: "valid",
      announceReason: "",
      notificationTitle: "Statut de votre compte",
      notificationMessage: "Votre compte a été validé avec succès !",
    );
    CacheManager.instance.clearAdminCache();
  }

  Future<void> rejectUser(AppUserData userData, String reason) async {
    await _updateUserAndMarket(
      userData: userData,
      userStatus: "rejected",
      userReason: reason,
      marketStatus: "blocked",
      marketInfos: reason,
      announceStatus: "blocked",
      announceReason: reason,
      notificationTitle: "Statut de votre compte",
      notificationMessage:
          "La demande de validation de votre compte a été rejetée. Raison : $reason",
    );
  }

  Future<void> pendingMarket(AppUserData userData) async {
    await _updateUserAndMarket(
      userData: userData,
      marketStatus: "pending",
      marketInfos: "",
      announceStatus: "pending",
      announceReason: "",
      notificationTitle: "Statut de votre boutique",
      notificationMessage: "Votre boutique a été mise en cours d'examen",
    );
  }

  Future<void> approveMarket(AppUserData userData) async {
    await _updateUserAndMarket(
      userData: userData,
      marketStatus: "valid",
      marketInfos: "",
      announceStatus: "valid",
      announceReason: "",
      notificationTitle: "Statut de votre boutique",
      notificationMessage: "Votre boutique a été validée avec succès !",
    );
  }

  Future<void> rejectMarket(AppUserData userData, String reason) async {
    await _updateUserAndMarket(
      userData: userData,
      marketStatus: "blocked",
      marketInfos: reason,
      announceStatus: "blocked",
      announceReason: reason,
      notificationTitle: "Statut de votre boutique",
      notificationMessage: "Votre boutique a été bloquée. Raison : $reason",
    );
  }

  Stream<int> guestCountStream() {
    return appUserCollection
        .where('isGuest', isEqualTo: true)
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) => snapshot.docs.length);
  }

  Future<bool> createUser({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    required Map<String, dynamic> userSettings,
    required Map<String, dynamic> favorite,
  }) async {
    try {
      final callable = functions.httpsCallable('createUser');
      final result = await callable.call({
        "name": name,
        "email": email,
        "phoneNumber": phoneNumber,
        "password": password,
        "userSettings": userSettings,
        "createdAt": DateTime.now().toIso8601String(),
        "favorite": favorite,
      });

      final data = Map<String, dynamic>.from(result.data);

      if (data["success"] == true) {
        return true;
      } else {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Erreur création utilisateur",
          type: NotificationType.error,
        );
        return false;
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: "Erreur inconnue: $e",
        type: NotificationType.error,
      );
      return false;
    }
  }

  static void clearAdminTokensCache() {
    _cachedAdminTokens = null;
    _adminTokensCacheTime = null;
  }

  Future<void> enableUser(AppUserData userData) async {
    try {
      final callable = functions.httpsCallable('enableUser');
      final result = await callable.call({"uid": userData.uid});
      final data = Map<String, dynamic>.from(result.data);

      if (data["success"] == true) {
        if (userData.userSettings.role == "vendor") {
          final batch = FirebaseFirestore.instance.batch();

          batch.update(userCollection.doc(userData.uid), {
            'settings.status': 'check',
            'settings.reason': "",
          });

          if (userData.marketId.isNotEmpty) {
            final marketRef = FirebaseFirestore.instance
                .collection("markets")
                .doc(userData.marketId);

            batch.update(marketRef, {'status': 'valid', 'statusInfos': ""});

            final announcesSnapshot = await FirebaseFirestore.instance
                .collection("announces")
                .where('marketId', isEqualTo: userData.marketId)
                .get();

            for (var doc in announcesSnapshot.docs) {
              batch.update(doc.reference, {
                'status': 'valid',
                'statusInfos': "",
              });
            }
          }

          await batch.commit();
        }

        NotificationExtension.showGetXNotification(
          message: "✅ Utilisateur activé avec succès",
          type: NotificationType.success,
        );

        if (userData.userSettings.allowNotification) {
          await _notify.sendNotification(
            type: "user",
            tokens: [userData.fcmToken],
            title: "Statut de votre compte",
            message: "Votre compte a été réactivé avec succès !",
          );
        }
      } else {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Erreur activation utilisateur",
          type: NotificationType.error,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: "Erreur inconnue: $e",
        type: NotificationType.error,
      );
    }
  }

  Future<void> disableUser(AppUserData userData) async {
    try {
      final callable = functions.httpsCallable('disableUser');
      final result = await callable.call({"uid": userData.uid});
      final data = Map<String, dynamic>.from(result.data);

      if (data["success"] == true) {
        if (userData.userSettings.role == "vendor") {
          final batch = FirebaseFirestore.instance.batch();

          batch.update(userCollection.doc(userData.uid), {
            'settings.status': 'rejected',
            'settings.reason':
                "Compte suspendu. Veuillez contacter le service client.",
          });

          if (userData.marketId.isNotEmpty) {
            final marketRef = FirebaseFirestore.instance
                .collection("markets")
                .doc(userData.marketId);

            batch.update(marketRef, {
              'status': 'blocked',
              'statusInfos': "Compte suspendu",
            });

            final announcesSnapshot = await FirebaseFirestore.instance
                .collection("announces")
                .where('marketId', isEqualTo: userData.marketId)
                .get();

            for (var doc in announcesSnapshot.docs) {
              batch.update(doc.reference, {
                'status': 'blocked',
                'statusInfos': "Compte suspendu",
              });
            }
          }

          await batch.commit();
        }

        NotificationExtension.showGetXNotification(
          message: "⛔ Utilisateur désactivé",
          type: NotificationType.success,
        );

        if (userData.userSettings.allowNotification) {
          await _notify.sendNotification(
            type: "user",
            tokens: [userData.fcmToken],
            title: "Statut de votre compte",
            message: "Compte suspendu. Veuillez contacter le service client.",
          );
        }
      } else {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Erreur désactivation utilisateur",
          type: NotificationType.error,
        );
      }

      CacheManager.instance.clearAdminCache();
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: "Erreur inconnue: $e",
        type: NotificationType.error,
      );
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      final callable = functions.httpsCallable('deleteUser');
      final result = await callable.call({"uid": uid});
      final data = Map<String, dynamic>.from(result.data);

      if (data["success"] == true) {
        NotificationExtension.showGetXNotification(
          message: "🗑️ Utilisateur supprimé avec succès",
          type: NotificationType.success,
        );
      } else {
        NotificationExtension.showGetXNotification(
          message: data["message"] ?? "Erreur suppression utilisateur",
          type: NotificationType.error,
        );
      }
    } catch (e) {
      NotificationExtension.showGetXNotification(
        message: "Erreur inconnue: $e",
        type: NotificationType.error,
      );
    }
  }

  Stream<List<AppUserData>> getCurrentlyOnlineUsers() {
    final fiveMinutesAgo = DateTime.now().subtract(const Duration(minutes: 5));

    return userCollection
        .where('settings.lastLogin', isGreaterThan: fiveMinutesAgo)
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AppUserData.fromFirestore(doc))
              .toList();
        });
  }

  Stream<Map<String, int>> getConnectionStats() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month, 1);

    return userCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      int todayCount = 0;
      int weekCount = 0;
      int monthCount = 0;
      int totalCount = 0;
      int onlineCount = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final lastLogin = _parseStatsDate(data['settings']?['lastLogin']);
        totalCount++;

        if (lastLogin.isAfter(todayStart)) todayCount++;
        if (lastLogin.isAfter(weekStart)) weekCount++;
        if (lastLogin.isAfter(monthStart)) monthCount++;

        if (lastLogin.isAfter(
          DateTime.now().subtract(const Duration(minutes: 5)),
        )) {
          onlineCount++;
        }
      }

      return {
        'today': todayCount,
        'week': weekCount,
        'month': monthCount,
        'total': totalCount,
        'online': onlineCount,
      };
    });
  }

  Stream<List<Map<String, dynamic>>> getDailyConnections({int days = 7}) {
    final startDate = DateTime.now().subtract(Duration(days: days));

    return userCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      final Map<String, int> dailyCount = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final lastLogin = _parseStatsDate(data['settings']?['lastLogin']);

        if (lastLogin.isAfter(startDate)) {
          final dateKey =
              '${lastLogin.year}-${lastLogin.month.toString().padLeft(2, '0')}-${lastLogin.day.toString().padLeft(2, '0')}';
          dailyCount[dateKey] = (dailyCount[dateKey] ?? 0) + 1;
        }
      }

      return dailyCount.entries.map((entry) {
        final parts = entry.key.split('-');
        return {
          'date': DateTime(
            int.parse(parts[0]),
            int.parse(parts[1]),
            int.parse(parts[2]),
          ),
          'count': entry.value,
          'label': '${parts[2]}/${parts[1]}',
        };
      }).toList()..sort(
        (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
      );
    });
  }

  DateTime _parseStatsDate(dynamic value) {
    if (value == null) return DateTime(2000);
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime(2000);
      }
    }
    return DateTime(2000);
  }

  Stream<Map<String, int>> getUserStatsByRole() {
    return userCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      final Map<String, int> roleCount = {
        'client': 0,
        'vendor': 0,
        'admin': 0,
        'supAdmin': 0,
      };

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final role = data['settings']?['role'] ?? 'client';
        roleCount[role] = (roleCount[role] ?? 0) + 1;
      }

      return roleCount;
    });
  }

  Stream<List<AppUserData>> getRecentLogins({int limit = 50}) {
    return userCollection
        .orderBy('settings.lastLogin', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: false)
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AppUserData.fromFirestore(doc))
              .toList();
        });
  }

  Stream<Map<String, int>> getHourlyActivity() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    return userCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      final Map<String, int> hourlyCount = {};

      for (var i = 0; i < 24; i++) {
        hourlyCount[i.toString().padLeft(2, '0')] = 0;
      }

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final lastLogin = _parseStatsDate(data['settings']?['lastLogin']);

        if (lastLogin.isAfter(todayStart)) {
          final hour = lastLogin.hour.toString().padLeft(2, '0');
          hourlyCount[hour] = (hourlyCount[hour] ?? 0) + 1;
        }
      }

      return hourlyCount;
    });
  }

  Stream<List<Map<String, dynamic>>> getHourlyActivityChart() {
    return getHourlyActivity().map((hourlyData) {
      return hourlyData.entries.map((entry) {
          return {'hour': '${entry.key}h', 'count': entry.value};
        }).toList()
        ..sort((a, b) => (a['hour'] as String).compareTo(b['hour'] as String));
    });
  }

  Future<void> updateUserLastLogin(String uid) async {
    try {
      await userCollection.doc(uid).update({
        'settings.lastLogin': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Erreur mise à jour lastLogin: $e');
    }
  }

  Stream<Map<String, dynamic>> getActivityPeaks() {
    return getHourlyActivity().map((hourlyData) {
      int maxCount = 0;
      String peakHour = '00';

      hourlyData.forEach((hour, count) {
        if (count > maxCount) {
          maxCount = count;
          peakHour = hour;
        }
      });

      final totalToday = hourlyData.values.reduce((a, b) => a + b);

      return {
        'peakHour': '$peakHour:00',
        'peakCount': maxCount,
        'totalToday': totalToday,
        'averagePerHour': totalToday > 0 ? (totalToday / 24).round() : 0,
      };
    });
  }

  Stream<List<Map<String, dynamic>>> getUserGrowth({int months = 12}) {
    final startDate = DateTime.now().subtract(Duration(days: months * 30));

    return userCollection.snapshots(includeMetadataChanges: false).map((
      snapshot,
    ) {
      final Map<String, int> monthlyGrowth = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final createdAt = _parseStatsDate(data['createdAt']);

        if (createdAt.isAfter(startDate)) {
          final monthKey =
              '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}';
          monthlyGrowth[monthKey] = (monthlyGrowth[monthKey] ?? 0) + 1;
        }
      }

      return monthlyGrowth.entries.map((entry) {
        final parts = entry.key.split('-');
        return {
          'month': '${parts[1]}/${parts[0].substring(2)}',
          'count': entry.value,
          'date': DateTime(int.parse(parts[0]), int.parse(parts[1]), 1),
        };
      }).toList()..sort(
        (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
      );
    });
  }
}
