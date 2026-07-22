import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class DeviceService {
  static final _storage = FlutterSecureStorage();
  static const _deviceIdKey = 'deviceId';

  static Future<String> getDeviceId() async {
    String? deviceId = await _storage.read(key: _deviceIdKey);
    if (deviceId != null) return deviceId;

    var uuid = const Uuid();
    deviceId = uuid.v4();

    await _storage.write(key: _deviceIdKey, value: deviceId);

    return deviceId;
  }
}
