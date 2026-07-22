import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/review.dart';

class MarketStats {
  final int totalViews;
  final int averageViews;
  final int maxViews;
  final DateTime? maxViewsDate;
  final Map<String, int> dailyData;
  final int daysCount;

  MarketStats({
    required this.totalViews,
    required this.averageViews,
    required this.maxViews,
    required this.maxViewsDate,
    required this.dailyData,
    required this.daysCount,
  });
}

class Market {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String localization;
  final String logo;
  final String previewImage;
  final String category;
  final String phoneNumber;
  final String status;
  final String statusInfos;
  final DateTime createdAt;
  final List<Review> reviews;
  final int views;
  final String seeStats;
  final DateTime seeStatsDate;

  Market({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.localization,
    required this.logo,
    required this.previewImage,
    required this.category,
    required this.phoneNumber,
    required this.status,
    required this.statusInfos,
    required this.createdAt,
    required this.reviews,
    required this.views,
    required this.seeStats, //pending, expired, allowed, denied
    required this.seeStatsDate,
  });

  double getAverageRating() {
    if (reviews.isEmpty) return 0.0;

    double total = reviews.fold(0.0, (sum, review) => sum + review.rating);
    return double.parse((total / reviews.length).toStringAsFixed(1));
  }

  int getNumberOfComments() {
    return reviews.where((r) => r.comment.trim().isNotEmpty).length;
  }

  factory Market.fromMap(Map<String, dynamic> data) {
    return Market(
      id: (data['id'] is String) ? data['id'] : '',
      ownerId: (data['ownerId'] is String) ? data['ownerId'] : '',
      name: (data['name'] is String) ? data['name'] : '',
      description: (data['description'] is String) ? data['description'] : '',
      localization: (data['localization'] is String)
          ? data['localization']
          : '',
      logo: (data['logo'] is String) ? data['logo'] : '',
      views: (data['views'] is int) ? data['views'] : 0,
      previewImage: (data['previewImage'] is String)
          ? data['previewImage']
          : '',
      category: (data['category'] is String) ? data['category'] : '',
      phoneNumber: (data['phoneNumber'] is String) ? data['phoneNumber'] : '',
      status: (data['status'] is String) ? data['status'] : '',
      statusInfos: (data['statusInfos'] is String) ? data['statusInfos'] : '',
      createdAt: _parseDate(data['createdAt']),
      reviews: (data['reviews'] is List)
          ? (data['reviews'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Review.fromMap(e))
                .toList()
          : [],
      seeStats: (data['seeStats'] is String) ? data['seeStats'] : 'expired',
      seeStatsDate: _parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'localization': localization,
      'logo': logo,
      'previewImage': previewImage,
      'category': category,
      'phoneNumber': phoneNumber,
      'status': status,
      'statusInfos': statusInfos,
      'createdAt': createdAt,
      'reviews': reviews.map((e) => e.toMap()).toList(),
      'seeStats': seeStats,
      'seeStatsDate': seeStatsDate,
      'views': views,
    };
  }

  Market copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? description,
    String? localization,
    String? logo,
    String? previewImage,
    String? category,
    String? phoneNumber,
    String? status,
    String? statusInfos,
    DateTime? createdAt,
    List<Review>? reviews,
    int? views,
    String? seeStats,
    DateTime? seeStatsDate,
  }) {
    return Market(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      localization: localization ?? this.localization,
      logo: logo ?? this.logo,
      previewImage: previewImage ?? this.previewImage,
      category: category ?? this.category,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      status: status ?? this.status,
      statusInfos: statusInfos ?? this.statusInfos,
      createdAt: createdAt ?? this.createdAt,
      reviews: reviews ?? this.reviews,
      views: views ?? this.views,
      seeStats: seeStats ?? this.seeStats,
      seeStatsDate: seeStatsDate ?? this.seeStatsDate,
    );
  }
}

class FavoriteMarket {
  final Market market;
  final List<Announce> announces;

  FavoriteMarket({required this.market, required this.announces});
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
