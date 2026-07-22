import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kasuwa/Controllers/databaseChat.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/message.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/Auth/loginScreen.dart';
import 'package:kasuwa/Views/Auth/registerScreen.dart';
import 'package:kasuwa/Views/chats/chatScreen.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:shimmer/shimmer.dart';

class ChatListScreen extends StatefulWidget {
  final AppUserData? userData;
  final List<Announce> allAnnounces;
  final List<Market> allMarkets;
  final Market? myMarket;
  final bool isInNavBar;

  const ChatListScreen({
    super.key,
    required this.userData,
    required this.allAnnounces,
    required this.allMarkets,
    this.myMarket,
    this.isInNavBar = false,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late String selectedCategory;
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;
  late Stream<List<ChatResponse>> chatStream;

  // Cache pour éviter les reconstructions
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _setDefaultCategory();
    _searchController.addListener(_onSearchChanged);
    if (widget.userData != null) {
      chatStream = _chatService.getChats(
        ownerData: widget.userData!,
        allMarkets: widget.allMarkets,
      );
    }
  }

  void _setDefaultCategory() {
    if (widget.userData == null) {
      selectedCategory = "client";
      return;
    }

    final role = widget.userData!.userSettings.role;
    selectedCategory = switch (role) {
      "vendor" => "client",
      "client" => "vendor",
      "supAdmin" => "vendor",
      _ => "client",
    };
  }

  void _toggleSearch() {
    if (widget.userData == null) return;

    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkColor,
      body: widget.userData == null
          ? _buildLoginPrompt(message: tr('login_required'))
          : Column(
              children: [
                _buildHeader(),
                _buildSegmentedControl(),
                Expanded(child: _buildChatList()),
              ],
            ),
    );
  }

  Widget _buildLoginPrompt({String? message}) {
    return SafeArea(
      top: false,
      child: Scaffold(
        body: Stack(
          children: [
            Container(),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/splash_image.png',
                      width: 250,
                      height: 250,
                      fit: BoxFit.cover,
                    ),
                    Text(
                      tr('access_required'),
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message ?? tr('login_prompt'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Get.to(() => const LoginScreen()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF77CAF2),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.3),
                        ),
                        child: Text(
                          tr('login_button'),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: textPrimaryColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () =>
                          Get.to(() => RegisterScreen(userData: null)),
                      child: RichText(
                        text: TextSpan(
                          text: tr('no_account_prompt'),
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          children: [
                            TextSpan(
                              text: tr('register_link'),
                              style: GoogleFonts.poppins(
                                color: textPrimaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.only(top: 60, left: 0, right: 24, bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cardBackgroundColor.withOpacity(0.9),
            cardBackgroundColor.withOpacity(0.5),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          if (!widget.isInNavBar)
            IconButton(
              onPressed: Get.back,
              icon: const Icon(Icons.arrow_back_ios_sharp),
              color: textPrimaryColor,
            )
          else
            const SizedBox(width: 25),
          _buildAvatar(widget.userData!, widget.myMarket),
          const SizedBox(width: 16),
          Expanded(
            child: _isSearching
                ? _buildSearchField()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Messages",
                        style: GoogleFonts.poppins(
                          color: textPrimaryColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 28,
                        ),
                      ),
                      Text(
                        "Gérez vos conversations",
                        style: GoogleFonts.poppins(
                          color: textSecondaryColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 5),
          _buildSearchButton(),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: cardBackgroundColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: GoogleFonts.poppins(color: textPrimaryColor),
        decoration: InputDecoration(
          hintText: "Rechercher une conversation...",
          hintStyle: GoogleFonts.poppins(color: textSecondaryColor),
          prefixIcon: Icon(Icons.search, color: textSecondaryColor),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, color: textSecondaryColor),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: IconButton(
        icon: Icon(
          _isSearching ? Icons.close : Icons.search_rounded,
          color: textPrimaryColor,
        ),
        onPressed: _toggleSearch,
      ),
    );
  }

  Widget _buildSegmentedControl() {
    final role = widget.userData!.userSettings.role;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          if (role != 'client') _segBtn("Clients", "client"),
          _segBtn("Vendeurs", "vendor"),
          if (role != 'supAdmin') _segBtn("Administrateur", "supAdmin"),
        ],
      ),
    );
  }

  Widget _segBtn(String text, String value) {
    final selected = selectedCategory == value;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => selectedCategory = value),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                color: selected ? textPrimaryColor : textSecondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatItemSkeleton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor.withOpacity(.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey.shade700,
            highlightColor: Colors.grey.shade500,
            child: Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade700,
                  highlightColor: Colors.grey.shade500,
                  child: Container(
                    width: double.infinity,
                    height: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade700,
                  highlightColor: Colors.grey.shade500,
                  child: Container(width: 150, height: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    return StreamBuilder<List<ChatResponse>>(
      stream: chatStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.only(top: 16),
            itemCount: 3,
            itemBuilder: (context, i) => _buildChatItemSkeleton(),
          );
        }

        if (snapshot.hasError) {
          return _emptyState(
            icon: Icons.error_outline,
            message: "Erreur lors de la récupération des conversations",
          );
        }

        final chats = snapshot.data ?? [];
        final filtered = _filterChats(chats);

        if (filtered.isEmpty) {
          return _emptyState(
            icon: _searchQuery.isNotEmpty
                ? Icons.search_off
                : Icons.chat_outlined,
            message: _searchQuery.isNotEmpty
                ? "Aucune conversation trouvée pour \"$_searchQuery\""
                : "Aucune conversation",
          );
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.only(top: 16),
          itemCount: filtered.length,
          itemBuilder: (context, i) => _buildChatItem(filtered[i]),
        );
      },
    );
  }

  List<ChatResponse> _filterChats(List<ChatResponse> chats) {
    var filtered = chats
        .where(
          (c) => c.usersDataResponse
              .where((u) => u.userData.userSettings.role == selectedCategory)
              .isNotEmpty,
        )
        .toList();

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((chat) {
        final otherUser = chat.usersDataResponse.firstWhere(
          (u) => u.userData.uid != widget.userData!.uid,
          orElse: () => chat.usersDataResponse.first,
        );

        final marketName = otherUser.market?.name ?? '';
        final userName = otherUser.userData.name;
        final lastMessage = chat.chat.messages.isNotEmpty
            ? chat.chat.messages.last.content
            : '';

        return marketName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            userName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            lastMessage.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    filtered.sort((a, b) {
      final lastA = a.chat.messages.isNotEmpty
          ? a.chat.messages.last.createdAt
          : DateTime.fromMillisecondsSinceEpoch(0);
      final lastB = b.chat.messages.isNotEmpty
          ? b.chat.messages.last.createdAt
          : DateTime.fromMillisecondsSinceEpoch(0);
      return lastB.compareTo(lastA);
    });

    return filtered;
  }

  Widget _emptyState({required IconData icon, required String message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: textSecondaryColor),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              message,
              style: GoogleFonts.poppins(
                color: textSecondaryColor,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatItem(ChatResponse chatResponse) {
    final otherUser = chatResponse.usersDataResponse.firstWhere(
      (u) => u.userData.uid != widget.userData!.uid,
      orElse: () => chatResponse.usersDataResponse.first,
    );

    final last = chatResponse.chat.messages.isNotEmpty
        ? chatResponse.chat.messages.last
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.to(
            () => ChatDetailScreen(
              announceId: '',
              allAnnounces: widget.allAnnounces,
              userData: widget.userData,
              otherUserData: otherUser,
              allMarkets: widget.allMarkets,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBackgroundColor.withOpacity(.9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: cardBackgroundColor.withOpacity(.5),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    _buildAvatar(otherUser.userData, otherUser.market),
                    if (otherUser.userData.userSettings.status == 'check')
                      _verifiedIcon(),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(child: _buildChatInfo(chatResponse, otherUser, last)),
                _buildUnreadBadge(chatResponse),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatInfo(
    ChatResponse chat,
    AppUserDataResponse otherUser,
    Message? last,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                otherUser.market?.name ?? otherUser.userData.name,
                style: GoogleFonts.poppins(
                  color: textPrimaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              formatDate(last?.createdAt),
              style: GoogleFonts.poppins(
                color: textSecondaryColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (last != null) ...[
          Row(
            children: [
              Text(
                last.senderId == otherUser.userData.uid ? 'Lui : ' : 'Moi : ',
              ),
              Expanded(
                child: Text(
                  last.content,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.poppins(color: textSecondaryColor),
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildUnreadBadge(ChatResponse response) {
    final currentUserIndex = response.chat.participants.indexOf(
      widget.userData!.uid,
    );
    final unreadKey = response.chat.participants[currentUserIndex];
    final count = response.chat.unread[unreadKey] ?? 0;

    if (count == 0) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
      child: Text(
        count.toString(),
        style: GoogleFonts.poppins(color: textPrimaryColor, fontSize: 12),
      ),
    );
  }

  Widget _verifiedIcon() {
    return Positioned(
      left: 0,
      top: 0,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: textPrimaryColor,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.verified, color: accentColor, size: 14),
      ),
    );
  }

  Widget _buildAvatar(AppUserData user, Market? market) {
    final img = market?.logo ?? user.userSettings.profileUrl;
    final hasImage = img.isNotEmpty;
    final initial = (market?.name ?? user.name)[0].toUpperCase();

    return ClipOval(
      child: Container(
        width: 55,
        height: 55,
        color: Colors.grey.shade300,
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: img,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => _fallback(initial, user),
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _fallback(initial, user),
      ),
    );
  }

  Widget _fallback(String initial, AppUserData user) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getCategoryColor(user.userSettings.role),
            _getCategoryColor(user.userSettings.role).withOpacity(.7),
          ],
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.poppins(
            color: textPrimaryColor,
            fontWeight: FontWeight.w300,
            fontSize: 28,
          ),
        ),
      ),
    );
  }

  String formatDate(DateTime? date) {
    if (date == null) return "";

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);

    final diff = today.difference(d).inDays;

    if (diff == 0) {
      return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
    } else if (diff == 1) {
      return "Hier";
    } else if (diff < 7) {
      const names = [
        "Lundi",
        "Mardi",
        "Mercredi",
        "Jeudi",
        "Vendredi",
        "Samedi",
        "Dimanche",
      ];
      return names[date.weekday - 1];
    }

    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${(date.year % 100).toString().padLeft(2, '0')}";
  }

  Color _getCategoryColor(String role) {
    switch (role) {
      case 'vendor':
        return accentColor;
      case 'client':
        return successColor;
      default:
        return primaryColor;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
