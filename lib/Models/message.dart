import 'package:kasuwa/Models/market.dart';
import 'package:kasuwa/Models/user.dart';

class ChatResponse {
  final String id;
  final List<AppUserDataResponse> usersDataResponse;
  final Chat chat;

  ChatResponse({
    required this.id,
    required this.usersDataResponse,
    required this.chat,
  });
}

class AppUserDataResponse {
  final AppUserData userData;
  final Market? market;

  AppUserDataResponse({required this.userData, required this.market});
}

class Chat {
  final List<String> participants;
  final Map<String, int> unread; // {"uid1": 0, "uid2": 3}
  final List<Message> messages;

  Chat({
    required this.participants,
    required this.unread,
    required this.messages,
  });

  factory Chat.fromMap(Map<String, dynamic> data) {
    return Chat(
      participants: List<String>.from(data['participants'] ?? []),
      unread: Map<String, int>.from(
        (data['unread'] ?? {}).map(
          (key, value) => MapEntry(key, value is int ? value : 0),
        ),
      ),
      messages: (data['messages'] is List)
          ? (data['messages'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Message.fromMap(e))
                .toList()
          : [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'unread': unread,
      'messages': messages.map((e) => e.toMap()).toList(),
    };
  }
}

class Message {
  final String? announceId;
  final String content;
  final String senderId;
  final bool isRead;
  final DateTime createdAt;

  Message({
    required this.announceId,
    required this.content,
    required this.senderId,
    required this.isRead,
    required this.createdAt,
  });

  factory Message.fromMap(Map<String, dynamic> data) {
    return Message(
      announceId: data['announceId'] ?? '',
      content: data['content'] ?? '',
      senderId: data['senderId'] ?? '',
      isRead: data['isRead'] ?? false,
      createdAt: DateTime.tryParse(data['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'announceId': announceId,
      'content': content,
      'senderId': senderId,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
