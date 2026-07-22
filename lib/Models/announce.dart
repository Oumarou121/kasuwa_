import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Models/market.dart';

class AnnounceStats {
  final int totalAnnounces;
  final int activeAnnounces;
  final int totalViews;
  final int averageViews;
  final List<Map<String, dynamic>> topCategories;

  AnnounceStats({
    required this.totalAnnounces,
    required this.activeAnnounces,
    required this.totalViews,
    required this.averageViews,
    required this.topCategories,
  });
}

class Announce {
  final String id;
  final String title;
  final String description;
  final List<String> imageUrls;
  final double price;
  final String marketId;
  final DateTime createdAt;
  final bool isNegotiable;
  final String state;
  final String status;
  final String statusInfos;
  final String category;
  final int views;
  final Market? market;

  Announce({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrls,
    required this.price,
    required this.marketId,
    required this.createdAt,
    required this.isNegotiable,
    required this.state,
    required this.status,
    required this.statusInfos,
    required this.category,
    required this.views,
    this.market,
  });
  factory Announce.fromMap(Map<String, dynamic> data) {
    return Announce(
      id: (data['id'] is String) ? data['id'] : '',
      title: (data['title'] is String) ? data['title'] : '',
      description: (data['description'] is String) ? data['description'] : '',
      imageUrls: (data['imageUrls'] is List)
          ? (data['imageUrls'] as List).whereType<String>().toList()
          : [],
      price: (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0,
      marketId: (data['marketId'] is String) ? data['marketId'] : '',
      createdAt: _parseDate(data['createdAt']),
      isNegotiable: (data['isNegotiable'] is bool)
          ? data['isNegotiable']
          : false,
      views: (data['views'] is int) ? data['views'] : 0,
      state: (data['state'] is String) ? data['state'] : '',
      status: (data['status'] is String) ? data['status'] : '',
      statusInfos: (data['statusInfos'] is String) ? data['statusInfos'] : '',
      category: (data['category'] is String) ? data['category'] : '',
      market: (data['market'] is Map<String, dynamic>)
          ? Market.fromMap(data['market'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrls': imageUrls,
      'price': price,
      'marketId': marketId,
      'createdAt': createdAt,
      'isNegotiable': isNegotiable,
      'state': state,
      'status': status,
      'statusInfos': statusInfos,
      'category': category,
      'views': views,
    };
  }

  Announce copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? imageUrls,
    double? price,
    String? marketId,
    DateTime? createdAt,
    bool? isNegotiable,
    String? state,
    String? status,
    String? statusInfos,
    String? category,
    int? views,
    Market? market,
  }) {
    return Announce(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrls: imageUrls ?? this.imageUrls,
      price: price ?? this.price,
      marketId: marketId ?? this.marketId,
      createdAt: createdAt ?? this.createdAt,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      state: state ?? this.state,
      status: status ?? this.status,
      statusInfos: statusInfos ?? this.statusInfos,
      category: category ?? this.category,
      views: views ?? this.views,
      market: market ?? this.market,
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
