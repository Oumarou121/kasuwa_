import 'package:flutter/material.dart' hide Banner;
import 'package:get/get.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:kasuwa/Controllers/statsService.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:kasuwa/config/appTheme.dart';

class SellerStatsPage extends StatefulWidget {
  final Market market;
  final List<Announce> relatedProducts;
  final List<Announce> allAnnounces;
  final AppUserData userData;

  const SellerStatsPage({
    Key? key,
    required this.market,
    required this.userData,
    required this.allAnnounces,
    required this.relatedProducts,
  }) : super(key: key);

  @override
  _SellerStatsPageState createState() => _SellerStatsPageState();
}

class _SellerStatsPageState extends State<SellerStatsPage>
    with SingleTickerProviderStateMixin {
  final StatsService _statsService = StatsService();
  final List<String> _periods = ['day', 'week', 'month', '3months', 'year'];
  String _selectedPeriod = 'week';
  bool _isLoading = true;
  late TabController _tabController;

  MarketStats? _marketStats;
  AnnounceStats? _announceStats;
  List<Announce> _topAnnounces = [];
  List<Map<String, dynamic>> _detailedViews = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);

    try {
      final marketStats = await _statsService.getMarketViewsStats(
        widget.market.id,
        _selectedPeriod,
      );

      final announceStats = await _statsService.getAnnouncesStats(
        widget.market.id,
        _selectedPeriod,
      );

      final topAnnounces = await _statsService.getTopViewedAnnounces(
        widget.market.id,
        5,
      );

      final detailedViews = await _statsService.getDetailedViewsHistory(
        widget.market.id,
        _selectedPeriod,
      );

      setState(() {
        _marketStats = MarketStats(
          totalViews: marketStats['totalViews'],
          averageViews: marketStats['averageViews'],
          maxViews: marketStats['maxViews'],
          maxViewsDate: marketStats['maxViewsDate'],
          dailyData: Map<String, int>.from(marketStats['dailyData']),
          daysCount: marketStats['daysCount'],
        );

        _announceStats = AnnounceStats(
          totalAnnounces: announceStats['totalAnnounces'],
          activeAnnounces: announceStats['activeAnnounces'],
          totalViews: announceStats['totalViews'],
          averageViews: announceStats['averageViews'],
          topCategories: List<Map<String, dynamic>>.from(
            announceStats['topCategories'],
          ),
        );

        _topAnnounces = topAnnounces;
        _detailedViews = detailedViews;
      });
    } catch (e) {
      print('Error loading stats: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkColor,
      body: _isLoading ? _buildLoadingScreen() : _buildMainContent(),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
          ),
          const SizedBox(height: 20),
          Text(
            tr('loadingStats'),
            style: TextStyle(color: textPrimaryColor, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverAppBar(
            backgroundColor: darkColor,
            elevation: 0,
            pinned: true,
            floating: true,
            title: Text(
              tr('statistics'),
              style: TextStyle(
                color: textPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            actions: [_buildPeriodSelector()],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: primaryColor,
              labelColor: primaryColor,
              unselectedLabelColor: textSecondaryColor,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: [
                Tab(text: tr('overview')),
                Tab(text: tr('performances')),
                Tab(text: tr('announcements')),
              ],
            ),
          ),
        ];
      },
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildPerformanceTab(),
          _buildAnnouncesTab(),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return PopupMenuButton<String>(
      icon: Icon(Icons.calendar_today, color: textPrimaryColor),
      onSelected: (value) {
        setState(() => _selectedPeriod = value);
        _loadStats();
      },
      itemBuilder: (context) => _periods.map((period) {
        return PopupMenuItem(
          value: period,
          child: Row(
            children: [
              Icon(
                Icons.circle,
                color: _selectedPeriod == period
                    ? primaryColor
                    : textSecondaryColor,
                size: 12,
              ),
              const SizedBox(width: 8),
              Text(_getPeriodDisplayName(period)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildWelcomeCard(),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  title: tr('totalViews'),
                  value: _marketStats?.totalViews.toString() ?? '0',
                  icon: Icons.visibility,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  title: tr('averageViews'),
                  value: _marketStats?.averageViews.toString() ?? '0',
                  icon: Icons.trending_up,
                  color: successColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  title: tr('activeAnnouncements'),
                  value: _announceStats?.activeAnnounces.toString() ?? '0',
                  icon: Icons.shopping_bag,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  title: tr('announcementViews'),
                  value: _announceStats?.totalViews.toString() ?? '0',
                  icon: Icons.bar_chart,
                  color: warningColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildViewsChartCard(),
          const SizedBox(height: 20),
          if (_marketStats?.maxViewsDate != null) _buildBestDayCard(),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildPerformanceCard(),
          const SizedBox(height: 20),
          if (_announceStats?.topCategories.isNotEmpty ?? false)
            _buildCategoriesCard(),
          const SizedBox(height: 20),
          _buildDetailedViewsCard(),
        ],
      ),
    );
  }

  Widget _buildAnnouncesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTopAnnouncesCard(),
          const SizedBox(height: 20),
          _buildAnnouncesStatsCard(),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor.withOpacity(0.8), primaryColor],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: textPrimaryColor.withOpacity(0.2),
                child: Icon(Icons.store, color: textPrimaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.market.name,
                      style: TextStyle(
                        color: textPrimaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${tr('period')}: ${_getPeriodDisplayName(_selectedPeriod)}',
                      style: TextStyle(
                        color: textPrimaryColor.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            tr('performanceWell'),
            style: TextStyle(color: textPrimaryColor, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                value,
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(color: textSecondaryColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildViewsChartCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('viewsEvolution'),
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getPeriodDisplayName(_selectedPeriod),
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_marketStats?.dailyData.isNotEmpty ?? false)
            _buildAnimatedChart()
          else
            _buildEmptyState(tr('noDataAvailable')),
        ],
      ),
    );
  }

  Widget _buildAnimatedChart() {
    final dailyData = _marketStats!.dailyData;
    final maxValue = dailyData.values.reduce((a, b) => a > b ? a : b);
    final entries = dailyData.entries.toList();

    return Column(
      children: entries.asMap().entries.map((entry) {
        final index = entry.key;
        final data = entry.value;
        final percentage = maxValue > 0 ? data.value / maxValue : 0;

        return AnimatedContainer(
          duration: Duration(milliseconds: 300 + (index * 100)),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 60,
                child: Text(
                  data.key,
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 20,
                      decoration: BoxDecoration(
                        color: textPrimaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    AnimatedContainer(
                      duration: Duration(milliseconds: 600 + (index * 100)),
                      curve: Curves.easeOut,
                      height: 20,
                      width:
                          MediaQuery.of(context).size.width * 0.6 * percentage,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [accentColor, primaryColor],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                data.value.toString(),
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBestDayCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: successColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: successColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, color: successColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('recordViews'),
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_marketStats!.maxViews} ${tr('views')} ${tr('on')} ${_marketStats!.maxViewsDate!.day}/${_marketStats!.maxViewsDate!.month}',
                  style: TextStyle(color: textSecondaryColor, fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.trending_up, color: successColor),
        ],
      ),
    );
  }

  Widget _buildPerformanceCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('globalPerformance'),
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildPerformanceItem(
            tr('engagementRate'),
            '${((_marketStats?.averageViews ?? 0) / (_marketStats?.totalViews ?? 1) * 100).toStringAsFixed(1)}%',
            Icons.people_alt,
            successColor,
          ),
          _buildPerformanceItem(
            tr('growth'),
            '+12% ${tr('vsLastPeriod')}',
            Icons.trending_up,
            primaryColor,
          ),
          _buildPerformanceItem(
            tr('publishedAnnouncements'),
            _announceStats?.totalAnnounces.toString() ?? '0',
            Icons.add_box,
            accentColor,
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceItem(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: textPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: textPrimaryColor, fontSize: 14),
                ),
                Text(
                  value,
                  style: TextStyle(color: textSecondaryColor, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('popularCategories'),
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._announceStats!.topCategories.asMap().entries.map((entry) {
            final index = entry.key;
            final category = entry.value;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: textPrimaryColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _getCategoryColor(index),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: textPrimaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      category['category'] as String,
                      style: TextStyle(color: textPrimaryColor, fontSize: 14),
                    ),
                  ),
                  Text(
                    '${category['count']} ${tr('announcements')}',
                    style: TextStyle(color: textSecondaryColor, fontSize: 12),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDetailedViewsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('viewDetails'),
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          if (_detailedViews.isNotEmpty)
            ..._detailedViews.map((view) => _buildViewDetailItem(view))
          else
            _buildEmptyState(tr('noDetailsAvailable')),
        ],
      ),
    );
  }

  Widget _buildViewDetailItem(Map<String, dynamic> view) {
    final date = view['date'] as DateTime;

    int views = 0;
    if (view['views'] is int) {
      views = view['views'] as int;
    } else if (view['views'] is List) {
      views = (view['views'] as List).length;
    }

    int uniqueVisitors = 0;
    if (view['uniqueVisitors'] != null) {
      if (view['uniqueVisitors'] is int) {
        uniqueVisitors = view['uniqueVisitors'] as int;
      } else if (view['uniqueVisitors'] is List) {
        uniqueVisitors = (view['uniqueVisitors'] as List).length;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: textPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.calendar_today, color: primaryColor, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${date.day}/${date.month}/${date.year}',
                  style: TextStyle(color: textPrimaryColor, fontSize: 14),
                ),
                Text(
                  '$views ${tr('views')} • $uniqueVisitors ${tr('uniqueVisitors')}',
                  style: TextStyle(color: textSecondaryColor, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopAnnouncesCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('topAnnouncements'),
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tr('top5'),
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_topAnnounces.isEmpty)
            _buildEmptyState(tr('noAnnouncementsAvailable'))
          else
            ..._topAnnounces.asMap().entries.map((entry) {
              final announce = entry.value;
              final index = entry.key;
              return _buildTopAnnounceItem(announce, index);
            }),
        ],
      ),
    );
  }

  Widget _buildTopAnnounceItem(Announce announce, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: textPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getRankColor(index),
              borderRadius: BorderRadius.circular(8),
              gradient: index == 0
                  ? LinearGradient(
                      colors: [warningColor, primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: textPrimaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announce.title,
                  style: TextStyle(
                    color: textPrimaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${announce.views} ${tr('views')} • ${announce.price} ${tr('fcfa')}',
                  style: TextStyle(color: textSecondaryColor, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.visibility, color: primaryColor, size: 20),
            onPressed: () {
              Get.to(
                () => ProductScreen(
                  allAnnounces: widget.allAnnounces,
                  announce: announce,
                  relatedProducts: widget.relatedProducts,
                  market: widget.market,
                  userData: widget.userData,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncesStatsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textPrimaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('announcementStats'),
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildMiniStatCard(
                tr('total'),
                _announceStats?.totalAnnounces.toString() ?? '0',
                Icons.list,
              ),
              _buildMiniStatCard(
                tr('active'),
                _announceStats?.activeAnnounces.toString() ?? '0',
                Icons.check_circle,
              ),
              _buildMiniStatCard(
                tr('avgViews'),
                _announceStats?.averageViews.toString() ?? '0',
                Icons.visibility,
              ),
              _buildMiniStatCard(
                tr('totalViews'),
                _announceStats?.totalViews.toString() ?? '0',
                Icons.bar_chart,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard(String title, String value, IconData icon) {
    return Container(
      width: 80,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: textPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: primaryColor, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: textPrimaryColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(color: textSecondaryColor, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.bar_chart, color: textSecondaryColor, size: 48),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: textSecondaryColor, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(int index) {
    final colors = [
      primaryColor,
      accentColor,
      successColor,
      warningColor,
      errorColor,
    ];
    return colors[index % colors.length];
  }

  Color _getRankColor(int index) {
    switch (index) {
      case 0:
        return primaryColor;
      case 1:
        return accentColor;
      case 2:
        return successColor;
      default:
        return Colors.grey;
    }
  }

  String _getPeriodDisplayName(String period) {
    switch (period) {
      case 'day':
        return tr('today');
      case 'week':
        return tr('thisWeek');
      case 'month':
        return tr('thisMonth');
      case '3months':
        return tr('threeMonths');
      case 'year':
        return tr('thisYear');
      default:
        return period;
    }
  }
}
