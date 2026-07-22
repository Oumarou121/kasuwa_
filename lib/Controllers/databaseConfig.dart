import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasuwa/Models/configuration.dart';

class ConfigService {
  final DocumentReference<Map<String, dynamic>> _configDoc = FirebaseFirestore
      .instance
      .collection("app_config")
      .doc("configuration");

  static Configuration? _cachedConfig;
  static DateTime? _configCacheTime;
  static const Duration _configCacheDuration = Duration(minutes: 5);

  Stream<Configuration> get streamConfig {
    return _configDoc.snapshots(includeMetadataChanges: false).map((doc) {
      if (doc.exists && doc.data() != null) {
        final config = Configuration.fromMap(doc.data()!);
        _cachedConfig = config;
        _configCacheTime = DateTime.now();
        return config;
      }
      return Configuration(
        isInMaintenance: false,
        adminNumber: '87762076',
        androidLatestVersion: '0.0.0',
        iosLatestVersion: '0.0.0',
        forceUpdate: false,
        updateMessage: 'Une nouvelle version est disponible.',
      );
    });
  }

  Future<Configuration> getConfig() async {
    if (_cachedConfig != null &&
        _configCacheTime != null &&
        DateTime.now().difference(_configCacheTime!) < _configCacheDuration) {
      return _cachedConfig!;
    }

    try {
      final doc = await _configDoc.get(
        const GetOptions(source: Source.serverAndCache),
      );

      if (doc.exists && doc.data() != null) {
        final config = Configuration.fromMap(doc.data()!);
        _cachedConfig = config;
        _configCacheTime = DateTime.now();
        return config;
      }

      return Configuration(
        isInMaintenance: false,
        adminNumber: '87762076',
        androidLatestVersion: '0.0.0',
        iosLatestVersion: '0.0.0',
        forceUpdate: false,
        updateMessage: 'Une nouvelle version est disponible.',
      );
    } catch (e) {
      if (_cachedConfig != null) {
        return _cachedConfig!;
      }

      return Configuration(
        isInMaintenance: false,
        adminNumber: '87762076',
        androidLatestVersion: '0.0.0',
        iosLatestVersion: '0.0.0',
        forceUpdate: false,
        updateMessage: 'Une nouvelle version est disponible.',
      );
    }
  }

  Future<void> updateField(String field, dynamic value) async {
    await _configDoc.update({field: value});
    _clearCache();
  }

  Future<void> updateConfig(Map<String, dynamic> data) async {
    await _configDoc.update(data);
    _clearCache();
  }

  Future<void> setConfig(Configuration config) async {
    await _configDoc.set(config.toMap(), SetOptions(merge: true));
    _clearCache();
  }

  static void _clearCache() {
    _cachedConfig = null;
    _configCacheTime = null;
  }

  Future<Configuration> getConfigOnce() async {
    // Retourne cache si récent
    if (_cachedConfig != null &&
        _configCacheTime != null &&
        DateTime.now().difference(_configCacheTime!) < _configCacheDuration) {
      return _cachedConfig!;
    }

    try {
      final doc = await _configDoc.get(const GetOptions(source: Source.cache));

      if (doc.exists && doc.data() != null) {
        final config = Configuration.fromMap(doc.data()!);
        _cachedConfig = config;
        _configCacheTime = DateTime.now();
        return config;
      }

      // Fallback: appelle getConfig() si cache vide
      return await getConfig();
    } catch (e) {
      return await getConfig();
    }
  }
}
