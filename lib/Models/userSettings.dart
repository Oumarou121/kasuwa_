import 'package:cloud_firestore/cloud_firestore.dart';

class UserSettings {
  final String profileUrl;
  final bool allowBiometric;
  final bool allowNotification;
  final String localization;
  final String language;
  final String theme;
  final String role;
  final String status;
  final bool isOver18;
  final String reason;
  final DateTime lastLogin;

  static const languages = {
    'French': 'fr',
    'English': 'en',
    'Haoussa': 'hu',
    'Arabe': 'ar',
  };
  static const themes = ['Automatic', 'Light', 'Dark'];

  UserSettings({
    required this.profileUrl,
    required this.allowBiometric,
    required this.allowNotification,
    required this.localization,
    required this.language,
    required this.theme,
    required this.role,
    required this.status,
    required this.reason,
    required this.isOver18,
    required this.lastLogin,
  });

  Map<String, dynamic> toMap() {
    return {
      'profileUrl': profileUrl,
      'allowBiometric': allowBiometric,
      'allowNotification': allowNotification,
      'language': language,
      'theme': theme,
      'role': role,
      'status': status,
      'reason': reason,
      'lastLogin': lastLogin.toIso8601String(),
    };
  }

  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    map = map ?? {};

    return UserSettings(
      profileUrl: (map['profileUrl'] is String) ? map['profileUrl'] : '',
      allowBiometric: (map['allowBiometric'] is bool)
          ? map['allowBiometric']
          : true,
      allowNotification: (map['allowNotification'] is bool)
          ? map['allowNotification']
          : true,
      isOver18: (map['isOver18'] is bool) ? map['isOver18'] : false,
      localization: (map['localization'] is String)
          ? map['localization']
          : 'Niamey',
      language: (map['language'] is String) ? map['language'] : 'fr',
      theme: (map['theme'] is String) ? map['theme'] : 'light',
      role: (map['role'] is String) ? map['role'] : '',
      status: (map['status'] is String) ? map['status'] : '',
      reason: (map['reason'] is String) ? map['reason'] : '',
      lastLogin: _parseDate(map['lastLogin']),
    );
  }

  UserSettings copyWith({
    String? profileUrl,
    bool? allowBiometric,
    bool? allowNotification,
    bool? isOver18,
    String? localization,
    String? language,
    String? theme,
    String? role,
    String? status,
    String? reason,
    DateTime? lastLogin,
  }) {
    return UserSettings(
      profileUrl: profileUrl ?? this.profileUrl,
      allowBiometric: allowBiometric ?? this.allowBiometric,
      allowNotification: allowNotification ?? this.allowNotification,
      isOver18: isOver18 ?? this.isOver18,
      localization: localization ?? this.localization,
      language: language ?? this.language,
      theme: theme ?? this.theme,
      role: role ?? this.role,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  static String getLabelFromCode(String code) {
    return languages.entries
        .firstWhere(
          (entry) => entry.value == code,
          orElse: () => MapEntry('Unknown', ''),
        )
        .key;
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
