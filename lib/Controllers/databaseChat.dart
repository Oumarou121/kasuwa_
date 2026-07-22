import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kasuwa/Controllers/database.dart';
import 'package:kasuwa/Controllers/notification_service.dart';
import 'package:kasuwa/Models/message.dart';
import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';

class ChatService {
  final CollectionReference<Map<String, dynamic>> chatsCollection =
      FirebaseFirestore.instance.collection("chats");

  static final Map<String, Chat> _chatCache = {};
  static final Map<String, List<Message>> _messagesCache = {};
  static final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 3);

  static void clearCache() {
    _chatCache.clear();
    _messagesCache.clear();
    _cacheTimestamps.clear();
  }

  static void clearChatCache(String chatId) {
    _chatCache.remove(chatId);
    _messagesCache.remove(chatId);
    _cacheTimestamps.remove(chatId);
  }

  bool _isCacheValid(String key) {
    if (!_cacheTimestamps.containsKey(key)) return false;
    return DateTime.now().difference(_cacheTimestamps[key]!) < _cacheDuration;
  }

  String getChatId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return "${sorted[0]}-${sorted[1]}";
  }

  Stream<List<ChatResponse>> getChats({
    required AppUserData ownerData,
    required List<Market> allMarkets,
  }) {
    return chatsCollection
        .where("participants", arrayContains: ownerData.uid)
        .snapshots()
        .asyncMap((snapshot) async {
          final List<ChatResponse> results = [];

          await Future.wait(
            snapshot.docs.map((doc) async {
              try {
                final data = doc.data();
                if (data.isEmpty) return;

                final chat = Chat.fromMap(data);
                _chatCache[doc.id] = chat;
                _cacheTimestamps[doc.id] = DateTime.now();

                final otherUsers = chat.participants
                    .where((e) => e != ownerData.uid)
                    .toList();

                final list = await Future.wait(
                  otherUsers.map((uid) async {
                    final user = await DatabaseService(uid).getUserData();
                    final market = allMarkets.firstWhereOrNull(
                      (m) => m.id == user.marketId,
                    );
                    return AppUserDataResponse(userData: user, market: market);
                  }),
                );

                results.add(
                  ChatResponse(id: doc.id, usersDataResponse: list, chat: chat),
                );
              } catch (e) {
                debugPrint("⚠️ Erreur ChatResponse: $e");
              }
            }),
          );

          return results;
        });
  }

  Future<String> createChatIfNotExists(String uid1, String uid2) async {
    final chatId = getChatId(uid1, uid2);
    final doc = chatsCollection.doc(chatId);

    try {
      final snapshot = await doc.get();
      if (!snapshot.exists) {
        await doc.set({
          "participants": [uid1, uid2],
          "messages": [],
          "unread": {uid1: 0, uid2: 0},
          "createdAt": DateTime.now().toIso8601String(),
        });

        clearChatCache(chatId);
      }

      return chatId;
    } catch (e) {
      debugPrint("❌ Erreur création chat : $e");
      rethrow;
    }
  }

  Future<void> sendMessage({
    required AppUserData userData,
    required Market? market,
    required AppUserData otherData,
    required Message message,
  }) async {
    final chatId = await createChatIfNotExists(userData.uid, otherData.uid);
    final doc = chatsCollection.doc(chatId);

    try {
      await doc.update({
        "messages": FieldValue.arrayUnion([message.toMap()]),
        "unread.${otherData.uid}": FieldValue.increment(1),
      });

      clearChatCache(chatId);

      await NotificationService().sendPush(
        title: market?.name ?? userData.name,
        message: message.content,
        tokens: [otherData.fcmToken],
        // image: market?.logo ?? userData.userSettings.profileUrl,
        type: 'message',
      );
    } catch (e) {
      debugPrint("❌ Erreur sendMessage : $e");
      rethrow;
    }
  }

  Future<void> markAsRead(String myUid, String otherUid) async {
    final chatId = getChatId(myUid, otherUid);

    await chatsCollection.doc(chatId).update({"unread.$myUid": 0});
    clearChatCache(chatId);
  }

  Future<List<Message>> getMessagesOnce(String myUid, String otherUid) async {
    final chatId = getChatId(myUid, otherUid);

    if (_isCacheValid("msg_$chatId") && _messagesCache.containsKey(chatId)) {
      return _messagesCache[chatId]!;
    }

    try {
      final snapshot = await chatsCollection.doc(chatId).get();

      if (!snapshot.exists) return [];

      final raw = snapshot.data()?["messages"] ?? [];

      final messages = raw
          .map<Message?>(
            (e) => e is Map<String, dynamic> ? Message.fromMap(e) : null,
          )
          .whereType<Message>()
          .toList();

      _messagesCache[chatId] = messages;
      _cacheTimestamps["msg_$chatId"] = DateTime.now();

      return messages;
    } catch (e) {
      debugPrint("❌ Erreur getMessagesOnce: $e");
      return [];
    }
  }

  Stream<List<Message>> getMessages(String myUid, String otherUid) {
    final chatId = getChatId(myUid, otherUid);

    return chatsCollection.doc(chatId).snapshots().map((snap) {
      if (!snap.exists) return [];

      final raw = snap.data()?["messages"] ?? [];

      try {
        return raw
            .map<Message?>(
              (e) => e is Map<String, dynamic> ? Message.fromMap(e) : null,
            )
            .whereType<Message>()
            .toList();
      } catch (e) {
        debugPrint("❌ Erreur stream messages: $e");
        return [];
      }
    });
  }

  Future<void> deleteMessage({
    required String chatId,
    required Message message,
  }) async {
    await chatsCollection.doc(chatId).update({
      "messages": FieldValue.arrayRemove([message.toMap()]),
    });

    clearChatCache(chatId);
  }

  Future<void> deleteChat(String chatId) async {
    await chatsCollection.doc(chatId).delete();

    clearChatCache(chatId);
  }
}
