class Configuration {
  final bool isInMaintenance;
  final String adminNumber;
  final String androidLatestVersion;
  final String iosLatestVersion;
  final bool forceUpdate;
  final String updateMessage;

  Configuration({
    required this.isInMaintenance,
    required this.adminNumber,
    required this.androidLatestVersion,
    required this.iosLatestVersion,
    required this.forceUpdate,
    required this.updateMessage,
  });

  factory Configuration.fromMap(Map<String, dynamic> data) {
    return Configuration(
      isInMaintenance: data['isInMaintenance'] is bool
          ? data['isInMaintenance']
          : false,
      adminNumber:
          data['adminNumber'] is String && data['adminNumber'].isNotEmpty
          ? data['adminNumber']
          : '87762076',
      androidLatestVersion: data['android_latest_version'] is String
          ? data['android_latest_version']
          : '0.0.0',
      iosLatestVersion: data['ios_latest_version'] is String
          ? data['ios_latest_version']
          : '0.0.0',
      forceUpdate: data['force_update'] is bool ? data['force_update'] : false,
      updateMessage: data['update_message'] is String
          ? data['update_message']
          : 'Une nouvelle version est disponible.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isInMaintenance': isInMaintenance,
      'adminNumber': adminNumber,
      'android_latest_version': androidLatestVersion,
      'ios_latest_version': iosLatestVersion,
      'force_update': forceUpdate,
      'update_message': updateMessage,
    };
  }
}
