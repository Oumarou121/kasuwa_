import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide Banner;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kasuwa/Controllers/databaseChat.dart';
import 'package:kasuwa/Models/announce.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/message.dart';
import 'package:kasuwa/Models/user.dart';
import 'package:kasuwa/Views/components/announceScreen.dart';
import 'package:kasuwa/config/appTheme.dart';
import 'package:shimmer/shimmer.dart';

class ChatDetailScreen extends StatefulWidget {
  final String? announceId;
  final List<Announce> allAnnounces;
  final AppUserDataResponse otherUserData;
  final AppUserData? userData;
  final List<Market> allMarkets;

  const ChatDetailScreen({
    super.key,
    required this.announceId,
    required this.allAnnounces,
    required this.otherUserData,
    required this.userData,
    required this.allMarkets,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen>
    with WidgetsBindingObserver {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<bool> _hasText = ValueNotifier(false);

  // ===== État des messages =====
  late List<Message> _allMessages;
  late Map<String, List<Message>> _groupedMessages;
  late List<String> _sortedDates;

  bool _isSending = false;
  List<Message> _pendingMessages = [];
  bool _userScrolledManually = false;
  bool _isFirstLoad = true;
  int _lastMessageCount = 0;
  bool _hasInitialLoaded = false;
  String? announceId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottomImmediate(); // ← Pas d'animation au démarrage!
    });

    _allMessages = [];
    _groupedMessages = {};
    _sortedDates = [];
    announceId = widget.announceId;

    _chatService.markAsRead(
      widget.userData!.uid,
      widget.otherUserData.userData.uid,
    );

    // ===== CLÉE: Charger les messages existants au démarrage =====
    _loadInitialMessages();

    _focusNode.addListener(_onFocusChanged);
    _scrollController.addListener(_onScrollChanged);
    _messageController.addListener(_onMessageChanged);
  }

  // ===== CLÉE: Charger les messages existants =====
  Future<void> _loadInitialMessages() async {
    try {
      final messages = await _chatService.getMessagesOnce(
        widget.userData!.uid,
        widget.otherUserData.userData.uid,
      );

      if (mounted) {
        setState(() {
          _allMessages = messages;
          _lastMessageCount = messages.length;
          _groupedMessages = _groupMessagesByDate(_allMessages);
          _sortedDates = _getSortedDates(_groupedMessages);
          _hasInitialLoaded = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottomImmediate();
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des messages: $e');
    }
  }

  void _updateMessagesData(List<Message> newMessages) {
    if (newMessages.length != _lastMessageCount) {
      _allMessages = newMessages;
      _lastMessageCount = newMessages.length;
      _groupedMessages = _groupMessagesByDate(_allMessages);
      _sortedDates = _getSortedDates(_groupedMessages);
      _isFirstLoad = false;

      // Auto-scroll si l'utilisateur n'a pas scrollé
      if (!_userScrolledManually) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });
      }
    }
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus && _isNearBottom()) {
      Future.delayed(const Duration(milliseconds: 50), () {
        _scrollToBottom();
      });
    }
  }

  void _onScrollChanged() {
    if (_scrollController.position.atEdge) {
      if (_scrollController.position.pixels ==
          _scrollController.position.maxScrollExtent) {
        _userScrolledManually = false;
      }
    } else {
      _userScrolledManually = true;
    }
  }

  void _onMessageChanged() {
    _hasText.value = _messageController.text.isNotEmpty;
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return false;
    final max = _scrollController.position.maxScrollExtent;
    final current = _scrollController.position.pixels;
    return (max - current) < 80;
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollToBottomImmediate() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  // @override
  // void didChangeMetrics() {
  //   final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;

  //   if (bottomInset > 0) {
  //     Future.delayed(const Duration(milliseconds: 50), () {
  //       _scrollToBottom(); // ← Avec animation quand clavier apparaît
  //     });
  //   }
  // }

  void _sendMessage() async {
    if (_isSending) return;

    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);

    Future.delayed(const Duration(milliseconds: 50), () {
      _scrollToBottom();
    });

    final pendingMessage = Message(
      announceId: announceId,
      content: text,
      senderId: widget.userData!.uid,
      isRead: false,
      createdAt: DateTime.now(),
    );

    announceId = '';

    _pendingMessages.add(pendingMessage);
    setState(() {});

    _messageController.clear();

    await _chatService.sendMessage(
      userData: widget.userData!,
      market: widget.allMarkets.firstWhereOrNull(
        (m) => m.id == widget.userData?.marketId,
      ),
      otherData: widget.otherUserData.userData,
      message: pendingMessage,
    );

    _pendingMessages.remove(pendingMessage);

    setState(() => _isSending = false);
  }

  // @override
  // void didChangeMetrics() {
  //   final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;

  //   if (bottomInset > 0) {
  //     Future.delayed(const Duration(milliseconds: 50), () {
  //       _scrollToBottom();
  //     });
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkColor,
      resizeToAvoidBottomInset: true,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: cardBackgroundColor,
      foregroundColor: textPrimaryColor,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: darkColor.withOpacity(0.5),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_ios_rounded, size: 18),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          _buildUserAvatar(),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.otherUserData.market?.name ??
                  widget.otherUserData.userData.name,
              style: GoogleFonts.poppins(
                color: textPrimaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          if (widget.otherUserData.userData.userSettings.status == 'check')
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: textPrimaryColor,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.verified_rounded, color: accentColor, size: 14),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return StreamBuilder<List<Message>>(
      stream: _chatService.getMessages(
        widget.userData!.uid,
        widget.otherUserData.userData.uid,
      ),
      builder: (context, snapshot) {
        // Gérer l'état de chargement initial
        if (snapshot.connectionState == ConnectionState.waiting &&
            !_hasInitialLoaded) {
          return _buildShimmerLoading();
        }

        // Mettre à jour les données du stream si disponibles
        if (snapshot.hasData) {
          final messages = snapshot.data!;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateMessagesData(messages);
          });
        }

        // État vide après le chargement initial
        if (_allMessages.isEmpty && _pendingMessages.isEmpty) {
          return _buildEmptyState();
        }

        // Construire la liste
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [darkColor, darkColor.withOpacity(0.95)],
            ),
          ),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _sortedDates.length + _pendingMessages.length,
            itemBuilder: (context, index) {
              // Messages en attente à la fin
              if (index >= _sortedDates.length) {
                final pendingIndex = index - _sortedDates.length;
                return _buildPendingBubble(_pendingMessages[pendingIndex]);
              }

              // Afficher les groupes de messages par date
              final date = _sortedDates[index];
              final messagesForDate = _groupedMessages[date]!;

              return _DateGroupWidget(
                key: ValueKey(date),
                allAnnounces: widget.allAnnounces,
                date: date,
                messages: messagesForDate,
                myUid: widget.userData!.uid,
                userData: widget.userData!,
                allMarkets: widget.allMarkets,
              );
            },
          ),
        );
      },
    );
  }

  List<String> _getSortedDates(Map<String, List<Message>> groupedMessages) {
    return groupedMessages.keys.toList()..sort((a, b) {
      if (a == "Aujourd'hui") return 1;
      if (b == "Aujourd'hui") return -1;
      if (a == "Hier") return 1;
      if (b == "Hier") return -1;
      return a.compareTo(b);
    });
  }

  Widget _buildPendingBubble(Message message) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.3),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                message.content,
                style: GoogleFonts.poppins(color: Colors.white70),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            _typingDots(),
          ],
        ),
      ),
    );
  }

  Widget _typingDots() {
    return SizedBox(
      width: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(3, (i) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: 5,
            height: 5,
            margin: EdgeInsets.only(bottom: i == 1 ? 2 : 0),
            decoration: BoxDecoration(
              color: textPrimaryColor.withOpacity(.8),
              shape: BoxShape.circle,
            ),
          );
        }),
      ),
    );
  }

  Map<String, List<Message>> _groupMessagesByDate(List<Message> messages) {
    final Map<String, List<Message>> groupedMessages = {};

    for (final message in messages) {
      final dateKey = _getDateKey(message.createdAt);
      if (!groupedMessages.containsKey(dateKey)) {
        groupedMessages[dateKey] = [];
      }
      groupedMessages[dateKey]!.add(message);
    }

    return groupedMessages;
  }

  String _getDateKey(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) return "Aujourd'hui";
    if (messageDate == yesterday) return "Hier";

    final nowWeekday = now.weekday;
    final startOfWeek = today.subtract(Duration(days: nowWeekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    if (messageDate.isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
        messageDate.isBefore(endOfWeek.add(const Duration(days: 1)))) {
      const days = [
        "Lundi",
        "Mardi",
        "Mercredi",
        "Jeudi",
        "Vendredi",
        "Samedi",
        "Dimanche",
      ];
      return days[messageDate.weekday - 1];
    }

    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey.shade800,
          highlightColor: Colors.grey.shade700,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            alignment: index % 2 == 0
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              width: 180,
              height: 25,
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: cardBackgroundColor.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              color: textSecondaryColor.withOpacity(0.5),
              size: 50,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Commencez la conversation',
            style: GoogleFonts.poppins(
              color: textSecondaryColor,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Envoyez votre premier message à ${widget.otherUserData.market?.name ?? widget.otherUserData.userData.name}',
            style: GoogleFonts.poppins(
              color: textSecondaryColor.withOpacity(0.7),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: darkColor.withOpacity(0.7),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: textSecondaryColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      focusNode: _focusNode,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: null,
                      style: GoogleFonts.poppins(
                        color: textPrimaryColor,
                        fontSize: 15,
                      ),
                      decoration: InputDecoration(
                        hintText: "Écrivez votre message...",
                        hintStyle: GoogleFonts.poppins(
                          color: textSecondaryColor.withOpacity(0.6),
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable: _hasText,
                    builder: (_, hasText, __) {
                      return AnimatedOpacity(
                        opacity: hasText ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: GestureDetector(
                          onTap: hasText
                              ? () {
                                  _messageController.clear();
                                  _hasText.value = false;
                                }
                              : null,
                          child: Icon(
                            Icons.close_rounded,
                            color: textSecondaryColor.withOpacity(0.6),
                            size: 18,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<bool>(
            valueListenable: _hasText,
            builder: (_, hasText, __) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryColor, primaryColor.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: _isSending
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: textPrimaryColor,
                          ),
                        )
                      : Icon(Icons.send_rounded, color: textPrimaryColor),
                  onPressed: (hasText && !_isSending) ? _sendMessage : null,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Stack(
      children: [
        _buildAvatar(),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: successColor,
              shape: BoxShape.circle,
              border: Border.all(color: cardBackgroundColor, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    final img =
        widget.otherUserData.market?.logo ??
        widget.otherUserData.userData.userSettings.profileUrl;
    final hasImage = img.isNotEmpty;

    final initial =
        (widget.otherUserData.market?.name ??
                widget.otherUserData.userData.name)[0]
            .toUpperCase();

    return ClipOval(
      child: Container(
        width: 45,
        height: 45,
        color: Colors.grey.shade300,
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: img,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) =>
                    _fallback(initial, widget.otherUserData.userData),
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _fallback(initial, widget.otherUserData.userData),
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
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

// ===== WIDGET INDÉPENDANT POUR CHAQUE GROUPE DE DATE =====
class _DateGroupWidget extends StatelessWidget {
  final String date;
  final List<Message> messages;
  final List<Market> allMarkets;
  final List<Announce> allAnnounces;
  final String myUid;
  final AppUserData userData;

  const _DateGroupWidget({
    required Key key,
    required this.userData,
    required this.allMarkets,
    required this.allAnnounces,
    required this.date,
    required this.messages,
    required this.myUid,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildDateSeparator(date),
        ...List.generate(messages.length, (index) {
          final message = messages[index];
          // Utiliser une clé unique combinant la date, l'index et l'ID du message
          final uniqueKey = '${date}_${index}_${message.content}';

          return _MessageBubbleWidget(
            userData: userData,
            allMarkets: allMarkets,
            allAnnounces: allAnnounces,
            key: ValueKey(uniqueKey),
            message: message,
            myUid: myUid,
          );
        }),
      ],
    );
  }

  Widget _buildDateSeparator(String date) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.transparent],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: cardBackgroundColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: textSecondaryColor.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Text(
              date,
              style: GoogleFonts.poppins(
                color: textSecondaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubbleWidget extends StatelessWidget {
  final List<Market> allMarkets;
  final List<Announce> allAnnounces;
  final AppUserData userData;
  final Message message;
  final String myUid;

  const _MessageBubbleWidget({
    required Key key,
    required this.allMarkets,
    required this.allAnnounces,
    required this.message,
    required this.userData,
    required this.myUid,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMe = message.senderId == myUid;
    final time = _formatTime(message.createdAt);
    Announce? currentAnnounce = allAnnounces.firstWhereOrNull(
      (a) => a.id == message.announceId,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (currentAnnounce != null)
              _buildMergedAnnounceMessage(currentAnnounce, isMe, time)
            else
              _buildSimpleMessage(isMe, time),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleMessage(bool isMe, String time) {
    return Column(
      crossAxisAlignment: isMe
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: isMe
                ? LinearGradient(
                    colors: [primaryColor, primaryColor.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      cardBackgroundColor.withOpacity(0.9),
                      cardBackgroundColor.withOpacity(0.7),
                    ],
                  ),
            borderRadius: BorderRadius.only(
              topLeft: isMe
                  ? const Radius.circular(20)
                  : const Radius.circular(4),
              topRight: isMe
                  ? const Radius.circular(4)
                  : const Radius.circular(20),
              bottomLeft: const Radius.circular(20),
              bottomRight: const Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            message.content,
            style: GoogleFonts.poppins(
              color: isMe ? textPrimaryColor : textPrimaryColor,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: EdgeInsets.only(left: isMe ? 0 : 12, right: isMe ? 12 : 0),
          child: Text(
            time,
            style: GoogleFonts.poppins(
              color: textSecondaryColor.withOpacity(0.6),
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMergedAnnounceMessage(
    Announce announce,
    bool isMe,
    String time,
  ) {
    return Column(
      crossAxisAlignment: isMe
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(Get.context!).size.width * 0.75,
          ),
          decoration: BoxDecoration(
            gradient: isMe
                ? LinearGradient(
                    colors: [primaryColor, primaryColor.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      cardBackgroundColor.withOpacity(0.9),
                      cardBackgroundColor.withOpacity(0.7),
                    ],
                  ),
            borderRadius: BorderRadius.only(
              topLeft: isMe
                  ? const Radius.circular(20)
                  : const Radius.circular(4),
              topRight: isMe
                  ? const Radius.circular(4)
                  : const Radius.circular(20),
              bottomLeft: const Radius.circular(20),
              bottomRight: const Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: isMe
                        ? const Radius.circular(20)
                        : const Radius.circular(4),
                    topRight: isMe
                        ? const Radius.circular(4)
                        : const Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        color: Colors.grey.shade300,
                        width: 50,
                        height: 50,
                        child: announce.imageUrls.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: announce.imageUrls.first,
                                fit: BoxFit.cover,
                              )
                            : const Icon(
                                Icons.image_not_supported_rounded,
                                color: Colors.grey,
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            announce.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: isMe ? textPrimaryColor : textPrimaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${announce.price} FCFA",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: isMe ? Colors.white70 : primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Get.to(
                          () => ProductScreen(
                            allAnnounces: allAnnounces,
                            announce: announce,
                            market: allMarkets.firstWhere(
                              (m) => m.id == announce.marketId,
                            ),
                            relatedProducts: allAnnounces
                                .where((a) => a.marketId == announce.marketId)
                                .toList(),
                            userData: userData,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? textPrimaryColor.withOpacity(0.2)
                              : primaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "Voir",
                          style: GoogleFonts.poppins(
                            color: isMe ? textPrimaryColor : textPrimaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: textPrimaryColor.withOpacity(isMe ? 0.15 : 0.08),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Text(
                  message.content,
                  style: GoogleFonts.poppins(
                    color: isMe ? textPrimaryColor : textPrimaryColor,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: EdgeInsets.only(left: isMe ? 0 : 12, right: isMe ? 12 : 0),
          child: Text(
            time,
            style: GoogleFonts.poppins(
              color: textSecondaryColor.withOpacity(0.6),
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
