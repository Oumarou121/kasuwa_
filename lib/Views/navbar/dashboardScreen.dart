import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:kasuwa/Controllers/databaseAdmin.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Views/components/utils.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Color successColor = const Color(0xFF00B894);
  final Color warningColor = const Color(0xFFFDCB6E);
  final Color errorColor = const Color(0xFFD63031);
  final AdminService _adminService = AdminService();

  late final Stream<List<AppUserData>> _usersStream;
  final List<AppUserData> _allUsers = [];
  final List<AppUserData> _pendingUsers = [];
  final List<AppUserData> _verifiedUsers = [];
  final List<AppUserData> _rejectedUsers = [];

  int _currentTabIndex = 0;
  final String _searchQuery = '';
  String _currentFilter = 'Date (plus récent)';
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();

    _usersStream = _adminService.getVendorsStream().doOnData(_handleNewData);
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _handleNewData(List<AppUserData> users) {
    _allUsers
      ..clear()
      ..addAll(users);
    _categorizeUsers();
  }

  void _categorizeUsers() {
    setState(() {
      _pendingUsers.clear();
      _verifiedUsers.clear();
      _rejectedUsers.clear();

      _pendingUsers.addAll(
        _allUsers.where(
          (user) =>
              user.userSettings.status == 'pending' &&
              user.userSettings.role == "vendor" &&
              (user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  user.email.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  )),
        ),
      );

      _verifiedUsers.addAll(
        _allUsers.where(
          (user) =>
              user.userSettings.status == 'check' &&
              user.userSettings.role == "vendor" &&
              (user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  user.email.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  )),
        ),
      );

      _rejectedUsers.addAll(
        _allUsers.where(
          (user) =>
              user.userSettings.status == 'rejected' &&
              user.userSettings.role == "vendor" &&
              (user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  user.email.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  )),
        ),
      );
    });
  }

  void _showDialogConfirm(AppUserData user) {
    showDialogConfirm(
      context: context,
      msg: tr('confirm_valid_user'),
      action1: () async {
        _approveUser(user);
      },
      action2: () {},
      contextParent: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    DateTime? lastPressed;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        final now = DateTime.now();
        if (lastPressed == null ||
            now.difference(lastPressed!) > const Duration(seconds: 2)) {
          lastPressed = now;
          NotificationExtension.showGetXNotification(
            message: tr('press_again_to_exit'),
            type: NotificationType.info,
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: StreamBuilder<List<AppUserData>>(
        stream: _usersStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return _buildMainContent();
        },
      ),
    );
  }

  Widget _buildMainContent() {
    return SafeArea(
      top: false,
      child: Stack(
        children: [
          Scaffold(
            appBar: _buildAppBar(),
            body: Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: IndexedStack(
                index: _currentTabIndex,
                children: [
                  _buildUserList(_pendingUsers, tr('pending'), warningColor),
                  _buildUserList(_verifiedUsers, tr('verified'), successColor),
                  _buildUserList(_rejectedUsers, tr('rejected'), errorColor),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: _buildFloatingNavBar(),
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        tr('dashboard'),
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold,
          color: textPrimaryColor,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.search, color: textPrimaryColor),
          onPressed: () async {
            final selectedUser = await showSearch<AppUserData?>(
              context: context,
              delegate: UserSearch(allUsers: _allUsers),
            );
            if (selectedUser != null) {
              _showUserDetails(selectedUser);
            }
          },
        ),
      ],
      iconTheme: IconThemeData(color: textPrimaryColor),
      elevation: 0,
    );
  }

  Widget _buildUserList(
    List<AppUserData> users,
    String title,
    Color badgeColor,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        users.length.toString(),
                        style: GoogleFonts.poppins(
                          color: textPrimaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (users.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.filter_alt, color: primaryColor),
                  onPressed: () => _showFilterOptions(),
                ),
            ],
          ),
        ),
        Expanded(
          child: users.isEmpty
              ? _buildEmptyState(title)
              : RefreshIndicator(
                  onRefresh: () async {
                    setState(() {
                      _categorizeUsers();
                    });
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: users.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final isLast = index == users.length - 1;
                      return Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 100 : 0),
                        child: _buildUserCard(users[index]),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String title) {
    return Center(
      child: SingleChildScrollView(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutQuint,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.scale(scale: value, child: child),
            );
          },
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        primaryColor.withOpacity(0.2),
                        Colors.transparent,
                      ],
                      stops: const [0.1, 1.0],
                      radius: 0.7,
                    ),
                  ),
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [primaryColor, primaryColor.withOpacity(0.6)],
                      stops: const [0.3, 1.0],
                    ).createShader(bounds),
                    child: const Icon(Iconsax.user_search, size: 64),
                  ),
                ),

                const SizedBox(height: 24),

                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [
                      textPrimaryColor.withOpacity(0.9),
                      textPrimaryColor.withOpacity(0.6),
                    ],
                    stops: const [0.5, 1.0],
                  ).createShader(bounds),
                  child: Text(
                    '${tr('no_users_found')} $title',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.7,
                  child: Column(
                    children: [
                      Text(
                        tr('all_users_up_to_date'),
                        style: GoogleFonts.poppins(
                          color: textSecondaryColor.withOpacity(0.9),
                          fontSize: 14,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('come_back_later'),
                        style: GoogleFonts.poppins(
                          color: textSecondaryColor.withOpacity(0.6),
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0.98),
                    duration: const Duration(milliseconds: 200),
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: GestureDetector(
                      onTap: () => _categorizeUsers(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardBackgroundColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: primaryColor.withOpacity(0.3),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withOpacity(0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Iconsax.refresh,
                              size: 20,
                              color: primaryColor,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              tr('refresh'),
                              style: GoogleFonts.poppins(
                                color: primaryColor,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(AppUserData user) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        _showUserDetails(user);
      },
      child: Container(
        decoration: BoxDecoration(
          color: cardBackgroundColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildUserAvatar(user),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: GoogleFonts.poppins(
                            color: textPrimaryColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: GoogleFonts.poppins(
                            color: textSecondaryColor,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _buildStatusIndicator(user.userSettings.status),
                ],
              ),
              const SizedBox(height: 16),
              _buildDocumentPreviews(user),
              // if (user.userSettings.status == 'pending')
              _buildActionButtons(user),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserAvatar(AppUserData user) {
    return Stack(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF77CAF2), Color(0xFFE67E22)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 54,
          height: 54,
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: textPrimaryColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: user.userSettings.profileUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: user.userSettings.profileUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF77CAF2),
                      ),
                    ),
                    errorWidget: (context, url, error) =>
                        Icon(Icons.broken_image, color: Colors.grey[400]!),
                    fadeInDuration: Duration(milliseconds: 300),
                  )
                : Center(
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusIndicator(String status) {
    Color color;
    IconData icon;
    String label;

    switch (status) {
      case 'check':
        color = successColor;
        icon = Icons.check_circle;
        label = tr('verified');
        break;
      case 'rejected':
        color = errorColor;
        icon = Icons.cancel;
        label = tr('rejected');
        break;
      default:
        color = warningColor;
        icon = Icons.access_time;
        label = tr('pending');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.poppins(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildDocumentPreviews(AppUserData user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DOCUMENTS',
          style: GoogleFonts.poppins(
            color: textSecondaryColor,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (user.ids.isNotEmpty)
                _buildDocumentPreview(tr('seller_photo'), user.ids[0]),
              if (user.ids.length > 1)
                _buildDocumentPreview(tr('id_front'), user.ids[1]),
              if (user.ids.length > 2)
                _buildDocumentPreview(tr('id_back'), user.ids[2]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentPreview(String label, String imageUrl) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: CachedNetworkImageProvider(imageUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(color: textSecondaryColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(AppUserData user) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          if (user.userSettings.status != "rejected")
            Expanded(
              child: TextButton.icon(
                icon: const Icon(Icons.close, size: 18),
                label: Text(tr('reject')),
                style: TextButton.styleFrom(
                  foregroundColor: errorColor,
                  backgroundColor: errorColor.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => _showRejectionDialog(user),
              ),
            ),
          if (user.userSettings.status != "check") ...[
            const SizedBox(width: 16),
            Expanded(
              child: TextButton.icon(
                icon: const Icon(Icons.check, size: 18),
                label: Text(tr('approve')),
                style: TextButton.styleFrom(
                  foregroundColor: successColor,
                  backgroundColor: successColor.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  _showDialogConfirm(user);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFloatingNavBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavBarItem(
              icon: Icons.pending_actions,
              label: tr('pending'),
              isActive: _currentTabIndex == 0,
              count: _pendingUsers.length,
              color: warningColor,
              onTap: () => _changeTab(0),
            ),
            _buildNavBarItem(
              icon: Icons.verified,
              label: tr('verified'),
              isActive: _currentTabIndex == 1,
              count: _verifiedUsers.length,
              color: successColor,
              onTap: () => _changeTab(1),
            ),
            _buildNavBarItem(
              icon: Icons.block,
              label: tr('rejected'),
              isActive: _currentTabIndex == 2,
              count: _rejectedUsers.length,
              color: errorColor,
              onTap: () => _changeTab(2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavBarItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required int count,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      icon,
                      color: isActive ? primaryColor : textSecondaryColor,
                      size: 24,
                    ),
                    if (count > 0)
                      Positioned(
                        top: -8,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            count.toString(),
                            style: GoogleFonts.poppins(
                              color: textPrimaryColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: isActive ? primaryColor : textSecondaryColor,
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _changeTab(int index) {
    setState(() {
      _currentTabIndex = index;
    });
  }

  Future<String> formatterPhoneNumber(String rawNumber) async {
    try {
      PhoneNumber phone = PhoneNumber.parse(rawNumber);
      return phone.formatNsn();
    } catch (e) {
      return rawNumber;
    }
  }

  void _showUserDetails(AppUserData user) async {
    String formatted = await formatterPhoneNumber(user.phoneNumber);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildUserAvatar(user),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name),
                              Text(user.email),
                              Text(
                                formatted,
                                style: GoogleFonts.poppins(
                                  color: textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildStatusIndicator(user.userSettings.status),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Divider(color: textSecondaryColor.withOpacity(0.2)),
                    const SizedBox(height: 16),
                    Text(
                      tr('verification_docs'),
                      style: GoogleFonts.poppins(
                        color: textSecondaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (user.ids.isNotEmpty)
                      _buildDocumentCard(tr('seller_photo'), user.ids[0]),
                    if (user.ids.length > 1)
                      _buildDocumentCard(tr('id_front'), user.ids[1]),
                    if (user.ids.length > 2)
                      _buildDocumentCard(tr('id_back'), user.ids[2]),
                    const SizedBox(height: 24),
                    Column(
                      children: [
                        if (user.userSettings.status != "check")
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                foregroundColor: successColor,
                                backgroundColor: successColor.withOpacity(0.1),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(tr('confirm_identity')),
                              onPressed: () {
                                _showDialogConfirm(user);
                              },
                            ),
                          ),
                        if (user.userSettings.status != "rejected") ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: errorColor,
                                side: BorderSide(color: errorColor),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(tr('reject_request')),
                              onPressed: () {
                                _showRejectionDialog(user);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDocumentCard(String title, String imageUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            _showFullScreenImage(imageUrl, title);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: cardBackgroundColor,
                    child: Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: cardBackgroundColor,
                    child: Center(child: Icon(Icons.error, color: errorColor)),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.zoom_in,
                      color: textPrimaryColor,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _showFullScreenImage(String imageUrl, String title) {
    Get.to(() => FullScreenImageViewer(title: title, imageUrl: imageUrl));
  }

  void _showRejectionDialog(AppUserData user) {
    final List<String> predefinedReasons = [
      'Informations incomplètes',
      'Documents non valides',
      'Non-respect des conditions',
      'Profil suspect',
      'Autre raison',
    ];

    String? selectedReason = 'Informations incomplètes';
    String customReason = '';
    bool showCustomInput = false;
    final TextEditingController customReasonController =
        TextEditingController();
    final formKey = GlobalKey<FormState>();
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 500 ? (screenWidth * 0.9) : 500.0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: cardBackgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: dialogWidth,
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('rejection_reason'),
                          style: TextStyle(
                            color: textPrimaryColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Sélecteur de raison
                        Text(
                          tr('select_reason'),
                          style: TextStyle(
                            color: textSecondaryColor,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: darkColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: primaryColor.withOpacity(0.3),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              dropdownColor: darkColor,
                              value: selectedReason,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: primaryColor,
                              ),
                              hint: Text(
                                'custom_reason',
                                style: TextStyle(color: textSecondaryColor),
                              ),
                              items: predefinedReasons.map((String reason) {
                                return DropdownMenuItem<String>(
                                  value: reason,
                                  child: Text(
                                    reason,
                                    style: TextStyle(color: textPrimaryColor),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() {
                                  selectedReason = newValue;
                                  showCustomInput = newValue == 'Autre raison';
                                  if (!showCustomInput) {
                                    customReasonController.clear();
                                  }
                                });
                              },
                            ),
                          ),
                        ),

                        // Champ de raison personnalisée
                        if (showCustomInput) ...[
                          const SizedBox(height: 20),
                          Text(
                            tr('custom_reason'),
                            style: TextStyle(
                              color: textSecondaryColor,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: customReasonController,
                            maxLines: 3,
                            style: TextStyle(color: textPrimaryColor),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: darkColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              hintText: tr('rejection_reason'),
                              hintStyle: TextStyle(color: textSecondaryColor),
                            ),
                            validator: (value) {
                              if (showCustomInput &&
                                  (value == null || value.isEmpty)) {
                                return tr('custom_reason');
                              }
                              return null;
                            },
                            onChanged: (value) => customReason = value,
                          ),
                        ],

                        const SizedBox(height: 30),

                        // Boutons d'action
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                tr('cancel'),
                                style: TextStyle(color: textSecondaryColor),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: errorColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                if (formKey.currentState!.validate()) {
                                  final rejectionReason = showCustomInput
                                      ? customReason
                                      : selectedReason ?? '';

                                  showDialogConfirm(
                                    isAlert: true,
                                    context: context,
                                    msg: tr('confirm_reject_user'),
                                    action1: () async {
                                      await _rejectUser(user, rejectionReason);
                                    },
                                    action2: () {
                                      Navigator.pop(context);
                                    },
                                    contextParent: null,
                                  );
                                }
                              },
                              child: Text(
                                tr('confirm_rejection'),
                                style: TextStyle(color: textPrimaryColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _rejectUser(AppUserData user, String reason) async {
    await _adminService.rejectUser(user, reason);

    setState(() {
      _categorizeUsers();
    });

    _showSuccessSnackbar(tr('request_rejected'));
  }

  Future<void> _approveUser(AppUserData user) async {
    await _adminService.approveUser(user);

    setState(() {
      _categorizeUsers();
    });

    _showSuccessSnackbar(tr('user_verified_success'));
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('filter_users'),
                    style: TextStyle(
                      color: textPrimaryColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildFilterOption(
                    context,
                    setModalState,
                    'Date (plus récent)',
                    Icons.date_range,
                    tr('sort_newest'),
                  ),
                  _buildFilterOption(
                    context,
                    setModalState,
                    'Date (plus ancien)',
                    Icons.date_range,
                    tr('sort_oldest'),
                  ),
                  _buildFilterOption(
                    context,
                    setModalState,
                    'Nom (A-Z)',
                    Icons.sort_by_alpha,
                    tr('sort_az'),
                  ),
                  _buildFilterOption(
                    context,
                    setModalState,
                    'Nom (Z-A)',
                    Icons.sort_by_alpha,
                    tr('sort_za'),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _applyFilters();
                        });
                        Navigator.pop(context);
                      },
                      child: Text(
                        tr('apply_filters'),
                        style: TextStyle(color: textPrimaryColor),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterOption(
    BuildContext context,
    StateSetter setModalState,
    String title,
    IconData icon,
    String text,
  ) {
    return InkWell(
      onTap: () {
        setModalState(() {
          _currentFilter = title;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: primaryColor),
            const SizedBox(width: 16),
            Text(text, style: TextStyle(color: textPrimaryColor, fontSize: 16)),
            const Spacer(),
            Icon(
              _currentFilter == title
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: _currentFilter == title
                  ? primaryColor
                  : textSecondaryColor,
            ),
          ],
        ),
      ),
    );
  }

  void _applyFilters() {
    switch (_currentFilter) {
      case 'Date (plus récent)':
        _sortAscending = false;
        _sortUsersByDate();
        break;
      case 'Date (plus ancien)':
        _sortAscending = true;
        _sortUsersByDate();
        break;
      case 'Nom (A-Z)':
        _sortAscending = true;
        _sortUsersByName();
        break;
      case 'Nom (Z-A)':
        _sortAscending = false;
        _sortUsersByName();
        break;
    }
  }

  void _sortUsersByDate() {
    _pendingUsers.sort(
      (a, b) => _sortAscending
          ? a.createdAt.compareTo(b.createdAt)
          : b.createdAt.compareTo(a.createdAt),
    );

    _verifiedUsers.sort(
      (a, b) => _sortAscending
          ? a.createdAt.compareTo(b.createdAt)
          : b.createdAt.compareTo(a.createdAt),
    );

    _rejectedUsers.sort(
      (a, b) => _sortAscending
          ? a.createdAt.compareTo(b.createdAt)
          : b.createdAt.compareTo(a.createdAt),
    );
  }

  void _sortUsersByName() {
    _pendingUsers.sort(
      (a, b) =>
          _sortAscending ? a.name.compareTo(b.name) : b.name.compareTo(a.name),
    );

    _verifiedUsers.sort(
      (a, b) =>
          _sortAscending ? a.name.compareTo(b.name) : b.name.compareTo(a.name),
    );

    _rejectedUsers.sort(
      (a, b) =>
          _sortAscending ? a.name.compareTo(b.name) : b.name.compareTo(a.name),
    );
  }

  void _showSuccessSnackbar(String message) {
    NotificationExtension.showGetXNotification(
      message: message,
      type: NotificationType.success,
    );
  }
}

class UserSearchDelegate extends SearchDelegate {
  final List<AppUserData> users;
  final Function(String) onSearch;

  UserSearchDelegate({required this.users, required this.onSearch});

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
          onSearch(query);
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    final results = users
        .where(
          (user) =>
              user.name.toLowerCase().contains(query.toLowerCase()) ||
              user.email.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final user = results[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: user.userSettings.profileUrl.isNotEmpty
                ? CachedNetworkImageProvider(user.userSettings.profileUrl)
                : null,
            child: user.userSettings.profileUrl.isEmpty
                ? const Icon(Icons.person)
                : null,
          ),
          title: Text(user.name),
          subtitle: Text(user.email),
          trailing: Icon(
            user.userSettings.status == 'check'
                ? Icons.verified
                : user.userSettings.status == 'rejected'
                ? Icons.block
                : Icons.pending,
            color: user.userSettings.status == 'check'
                ? Colors.green
                : user.userSettings.status == 'rejected'
                ? Colors.red
                : Colors.orange,
          ),
          onTap: () {
            close(context, user);
          },
        );
      },
    );
  }
}

class UserSearch extends SearchDelegate<AppUserData?> {
  final List<AppUserData> allUsers;

  UserSearch({required this.allUsers});

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: AppBarTheme(
        // backgroundColor: darkColor,
        titleTextStyle: GoogleFonts.poppins(
          color: textPrimaryColor,
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
        border: InputBorder.none,
      ),
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      icon: Icon(Icons.clear, color: textPrimaryColor),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    icon: Icon(Icons.arrow_back, color: textPrimaryColor),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchResults(context);

  Widget _buildSearchResults(BuildContext context) {
    final results = query.isEmpty
        ? allUsers
        : allUsers
              .where(
                (user) =>
                    user.name.toLowerCase().contains(query.toLowerCase()) ||
                    user.email.toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

    return results.isEmpty
        ? Center(
            child: Text(
              tr('no_users_found'),
              style: GoogleFonts.poppins(color: primaryColor, fontSize: 18),
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, index) => _buildUserCard(results[index], context),
          );
  }

  Widget _buildUserCard(AppUserData user, BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      color: cardBackgroundColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => close(context, user),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Stack(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF77CAF2), Color(0xFFE67E22)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: 54,
                        height: 54,
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: textPrimaryColor, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: user.userSettings.profileUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: user.userSettings.profileUrl,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF77CAF2),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) => Icon(
                                    Icons.broken_image,
                                    color: Colors.grey[400]!,
                                  ),
                                  fadeInDuration: Duration(milliseconds: 300),
                                )
                              : Center(
                                  child: Text(
                                    user.name.isNotEmpty
                                        ? user.name[0].toUpperCase()
                                        : '?',
                                    style: GoogleFonts.poppins(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimaryColor,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (user.userSettings.status == 'check')
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: successColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cardBackgroundColor,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.verified,
                          size: 12,
                          color: textPrimaryColor,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: GoogleFonts.poppins(
                        color: textSecondaryColor,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildStatusIndicator(user.userSettings.status),
                  ],
                ),
              ),

              Icon(Icons.chevron_right, color: textSecondaryColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(String status) {
    Color color;
    String label;

    switch (status) {
      case 'check':
        color = successColor;
        label = tr('check');
        break;
      case 'rejected':
        color = errorColor;
        label = tr('rejected');
        break;
      default:
        color = warningColor;
        label = tr('pending');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

extension _StreamExtension<T> on Stream<T> {
  Stream<T> doOnData(void Function(T data) Function) {
    return map((data) {
      Function(data);
      return data;
    });
  }
}

class FullScreenImageViewer extends StatefulWidget {
  final String imageUrl;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    required this.title,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: textPrimaryColor),
          title: Text(
            widget.title,
            style: GoogleFonts.poppins(color: textPrimaryColor),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            panEnabled: true,
            minScale: 0.5,
            maxScale: 4,
            child: CachedNetworkImage(
              imageUrl: widget.imageUrl,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
