import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';

class StatsSummary {
  final MarketStats marketStats;
  final AnnounceStats announceStats;
  final List<Announce> topViewedAnnounces;
  final List<Map<String, dynamic>> detailedViews;

  StatsSummary({
    required this.marketStats,
    required this.announceStats,
    required this.topViewedAnnounces,
    required this.detailedViews,
  });
}

class StatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> incrementAnnounceViews(
    String announceId,
    String marketId,
  ) async {
    try {
      await _firestore.collection('announces').doc(announceId).update({
        'views': FieldValue.increment(1),
        'lastViewedAt': FieldValue.serverTimestamp(),
      });

      await _recordAnnounceView(announceId, marketId);
    } catch (e) {
      print('Erreur lors de l\'incrémentation des vues: $e');
      rethrow;
    }
  }

  Future<void> incrementMarketViews(
    String marketId, {
    String? visitorId,
  }) async {
    try {
      final today = DateTime.now();
      final dateKey = '${today.year}-${today.month}-${today.day}';

      final dailyViewsRef = _firestore
          .collection('market_views')
          .doc(marketId)
          .collection('daily_views')
          .doc(dateKey);

      await dailyViewsRef.set({
        'date': Timestamp.fromDate(today),
        'views': FieldValue.increment(1),
        'uniqueVisitors': visitorId != null ? {visitorId} : {},
      }, SetOptions(merge: true));

      await _firestore
          .collection('market_views')
          .doc(marketId)
          .collection('view_history')
          .add({
            'timestamp': FieldValue.serverTimestamp(),
            'visitorId': visitorId,
            'date': Timestamp.fromDate(today),
          });
    } catch (e) {
      print('Erreur lors de l\'incrémentation des vues du marché: $e');
      rethrow;
    }
  }

  Future<void> _recordAnnounceView(String announceId, String marketId) async {
    try {
      await _firestore
          .collection('announces')
          .doc(announceId)
          .collection('view_history')
          .add({
            'timestamp': FieldValue.serverTimestamp(),
            'viewedAt': DateTime.now(),
          });
    } catch (e) {
      print('Erreur lors de l\'enregistrement de la vue: $e');
    }
  }

  Future<Map<String, dynamic>> getMarketViewsStats(
    String marketId,
    String period,
  ) async {
    DateTime startDate = _getStartDate(period);

    final viewsSnapshot = await _firestore
        .collection('market_views')
        .doc(marketId)
        .collection('daily_views')
        .where('date', isGreaterThanOrEqualTo: startDate)
        .get();

    return _processViewsData(viewsSnapshot.docs, period);
  }

  Future<List<Announce>> getTopViewedAnnounces(
    String marketId,
    int limit,
  ) async {
    final announcesSnapshot = await _firestore
        .collection('announces')
        .where('marketId', isEqualTo: marketId)
        .orderBy('views', descending: true)
        .limit(limit)
        .get();

    return announcesSnapshot.docs
        .map((doc) => Announce.fromMap(doc.data()))
        .toList();
  }

  Future<Map<String, dynamic>> getAnnouncesStats(
    String marketId,
    String period,
  ) async {
    DateTime startDate = _getStartDate(period);

    final announcesSnapshot = await _firestore
        .collection('announces')
        .where('marketId', isEqualTo: marketId)
        .where('createdAt', isGreaterThanOrEqualTo: startDate)
        .get();

    return _processAnnouncesStats(announcesSnapshot.docs);
  }

  Future<List<Map<String, dynamic>>> getDetailedViewsHistory(
    String marketId,
    String period,
  ) async {
    DateTime startDate = _getStartDate(period);

    final viewsSnapshot = await _firestore
        .collection('market_views')
        .doc(marketId)
        .collection('daily_views')
        .where('date', isGreaterThanOrEqualTo: startDate)
        .orderBy('date')
        .get();

    return viewsSnapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'date': (data['date'] as Timestamp).toDate(),
        'views': data['views'] ?? 0,
        'uniqueVisitors': data['uniqueVisitors'] ?? 0,
      };
    }).toList();
  }

  Future<StatsSummary> getStatsSummary(String marketId, String period) async {
    try {
      final marketStatsData = await getMarketViewsStats(marketId, period);
      final announcesStatsData = await getAnnouncesStats(marketId, period);
      final topAnnounces = await getTopViewedAnnounces(marketId, 10);
      final detailedViews = await getDetailedViewsHistory(marketId, period);

      final marketStats = MarketStats(
        totalViews: marketStatsData['totalViews'],
        averageViews: marketStatsData['averageViews'],
        maxViews: marketStatsData['maxViews'],
        maxViewsDate: marketStatsData['maxViewsDate'],
        dailyData: Map<String, int>.from(marketStatsData['dailyData']),
        daysCount: marketStatsData['daysCount'],
      );

      final announceStats = AnnounceStats(
        totalAnnounces: announcesStatsData['totalAnnounces'],
        activeAnnounces: announcesStatsData['activeAnnounces'],
        totalViews: announcesStatsData['totalViews'],
        averageViews: announcesStatsData['averageViews'],
        topCategories: List<Map<String, dynamic>>.from(
          announcesStatsData['topCategories'],
        ),
      );

      return StatsSummary(
        marketStats: marketStats,
        announceStats: announceStats,
        topViewedAnnounces: topAnnounces,
        detailedViews: detailedViews,
      );
    } catch (e) {
      print('Erreur lors de la récupération du résumé: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAnnounceDetailedStats(
    String announceId,
  ) async {
    try {
      final announceDoc = await _firestore
          .collection('announces')
          .doc(announceId)
          .get();

      if (!announceDoc.exists) {
        return {};
      }

      final announce = Announce.fromMap(announceDoc.data() ?? {});

      final viewHistorySnapshot = await _firestore
          .collection('announces')
          .doc(announceId)
          .collection('view_history')
          .get();

      return {
        'announceId': announceId,
        'title': announce.title,
        'totalViews': announce.views,
        'viewCount': viewHistorySnapshot.docs.length,
        'createdAt': announce.createdAt,
        // 'lastViewedAt': announce.lastViewedAt,
        'category': announce.category,
        'status': announce.status,
      };
    } catch (e) {
      print('Erreur lors de la récupération des stats de l\'annonce: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getMarketDetailedStats(String marketId) async {
    try {
      final marketDoc = await _firestore
          .collection('markets')
          .doc(marketId)
          .get();

      final announcesSnapshot = await _firestore
          .collection('announces')
          .where('marketId', isEqualTo: marketId)
          .get();

      final totalViews = announcesSnapshot.docs.fold<double>(
        0,
        (sum, doc) => sum + (doc.data()['views'] ?? 0),
      );

      return {
        'marketId': marketId,
        'marketName': marketDoc.data()?['name'] ?? 'N/A',
        'totalAnnounces': announcesSnapshot.docs.length,
        'activeAnnounces': announcesSnapshot.docs
            .where((doc) => doc.data()['status'] == 'active')
            .length,
        'totalViews': totalViews,
        'createdAt': marketDoc.data()?['createdAt'],
      };
    } catch (e) {
      print('Erreur lors de la récupération des stats du marché: $e');
      rethrow;
    }
  }

  DateTime _getStartDate(String period) {
    final now = DateTime.now();
    switch (period) {
      case 'week':
        return now.subtract(const Duration(days: 7));
      case 'month':
        return now.subtract(const Duration(days: 30));
      case '3months':
        return now.subtract(const Duration(days: 90));
      case 'year':
        return now.subtract(const Duration(days: 365));
      default:
        return now.subtract(const Duration(days: 1));
    }
  }

  Map<String, dynamic> _processViewsData(
    List<QueryDocumentSnapshot> docs,
    String period,
  ) {
    int totalViews = 0;
    int maxViews = 0;
    DateTime? maxViewsDate;

    final dailyData = <String, int>{};

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = (data['date'] as Timestamp).toDate();
      final views = data['views'] as int? ?? 0;

      totalViews += views;

      if (views > maxViews) {
        maxViews = views;
        maxViewsDate = date;
      }

      final String groupKey;
      if (period == 'week' || period == 'day') {
        groupKey = '${date.day}/${date.month}';
      } else if (period == 'month') {
        groupKey = 'Sem ${date.day ~/ 7 + 1}';
      } else {
        groupKey = '${date.month}/${date.year}';
      }

      dailyData[groupKey] = (dailyData[groupKey] ?? 0) + views;
    }

    final averageViews = docs.isNotEmpty ? totalViews / docs.length : 0;

    return {
      'totalViews': totalViews,
      'averageViews': averageViews.round(),
      'maxViews': maxViews,
      'maxViewsDate': maxViewsDate,
      'dailyData': dailyData,
      'daysCount': docs.length,
    };
  }

  Map<String, dynamic> _processAnnouncesStats(
    List<QueryDocumentSnapshot> docs,
  ) {
    if (docs.isEmpty) {
      return {
        'totalAnnounces': 0,
        'activeAnnounces': 0,
        'totalViews': 0,
        'averageViews': 0,
        'topCategories': [],
      };
    }

    final announces = docs
        .map((doc) => Announce.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
    final activeAnnounces = announces.where((a) => a.status == 'active').length;
    final totalViews = announces.fold(
      0,
      (sum, announce) => sum + (announce.views),
    );

    final categoryCount = <String, int>{};
    for (final announce in announces) {
      categoryCount[announce.category] =
          (categoryCount[announce.category] ?? 0) + 1;
    }

    final topCategories = categoryCount.entries
        .map((e) => {'category': e.key, 'count': e.value})
        .toList();

    return {
      'totalAnnounces': announces.length,
      'activeAnnounces': activeAnnounces,
      'totalViews': totalViews,
      'averageViews': totalViews ~/ announces.length,
      'topCategories': topCategories.take(5).toList(),
    };
  }
}
