import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Models/favorite.dart';
import 'package:kasuwa/Models/userSettings.dart';

class AppUser {
  final String uid;

  AppUser(this.uid);
}

class AppUserData {
  final String uid;
  final String name;
  final String email;
  final String phoneNumber;
  final String marketId;
  final List<String> ids;
  final String fcmToken;
  final String previewMarketId;
  final bool isActive;
  final UserSettings userSettings;
  final Favorite favorite;
  final DateTime createdAt;

  AppUserData({
    required this.uid,
    required this.name,
    required this.email,
    required this.marketId,
    required this.phoneNumber,
    required this.ids,
    required this.fcmToken,
    required this.userSettings,
    required this.previewMarketId,
    required this.isActive,
    required this.favorite,
    required this.createdAt,
  });

  factory AppUserData.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return AppUserData(
      uid: doc.id,
      name: (data['name'] is String) ? data['name'] : '',
      email: (data['email'] is String) ? data['email'] : '',
      phoneNumber: (data['phoneNumber'] is String) ? data['phoneNumber'] : '',
      ids: (data['ids'] is List)
          ? (data['ids'] as List).whereType<String>().toList()
          : [],
      fcmToken: (data['fcmToken'] is String) ? data['fcmToken'] : '',
      userSettings: (data['settings'] is Map<String, dynamic>)
          ? UserSettings.fromMap(data['settings'])
          : UserSettings(
              profileUrl: "",
              allowBiometric: true,
              allowNotification: true,
              localization: 'Niamey',
              language: "fr",
              theme: "dark",
              role: "client",
              status: "pending",
              isOver18: false,
              reason: "",
              lastLogin: DateTime.now(),
            ),
      favorite: (data['favorite'] is Map<String, dynamic>)
          ? Favorite.fromMap(data['favorite'])
          : Favorite(announces: [], markets: []),
      createdAt: _parseDate(data['createdAt']),
      marketId: (data['marketId'] is String) ? data['marketId'] : '',
      previewMarketId: (data['previewMarketId'] is String)
          ? data['previewMarketId']
          : '',
      isActive: (data['isActive'] is bool) ? data['isActive'] : false,
    );
  }

  AppUserData copyWith({
    String? uid,
    String? name,
    String? email,
    String? phoneNumber,
    String? marketId,
    List<String>? ids,
    String? fcmToken,
    String? previewMarketId,
    bool? isActive,
    UserSettings? userSettings,
    Favorite? favorite,
    DateTime? createdAt,
  }) {
    return AppUserData(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      marketId: marketId ?? this.marketId,
      ids: ids ?? this.ids,
      fcmToken: fcmToken ?? this.fcmToken,
      userSettings: userSettings ?? this.userSettings,
      favorite: favorite ?? this.favorite,
      createdAt: createdAt ?? this.createdAt,
      previewMarketId: previewMarketId ?? this.previewMarketId,
      isActive: isActive ?? this.isActive,
    );
  }
}

DateTime _parseDate(dynamic value) {
  if (value == null) return DateTime.now();

  if (value is Timestamp) return value.toDate();

  if (value is String) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return DateTime.now();
    }
  }

  return DateTime.now();
}
