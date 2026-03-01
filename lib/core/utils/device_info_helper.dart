import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class DeviceInfoHelper {
  static const String _deviceIdKey = 'device_id';
  static const Uuid _uuid = Uuid();

  static Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var deviceId = prefs.getString(_deviceIdKey);
    
    if (deviceId == null) {
      deviceId = 'app-${_uuid.v4()}';
      await prefs.setString(_deviceIdKey, deviceId);
    }
    
    return deviceId;
  }
  static Future<void> clearDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_deviceIdKey);
  }
}