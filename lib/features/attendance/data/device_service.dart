import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// A random id made the first time the app runs on this phone and kept on it.
/// The first phone an employee checks in from is linked to their account;
/// HR can reset it (new phone, reinstall, cleared app data).
class DeviceService {
  DeviceService._();

  static const _key = 'device_id';
  static String? _cached;

  static Future<String> id() async {
    final cached = _cached;
    if (cached != null) return cached;

    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_key);
    if (id == null || id.length < 16) {
      final random = Random.secure();
      id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await prefs.setString(_key, id);
    }
    return _cached = id;
  }
}
