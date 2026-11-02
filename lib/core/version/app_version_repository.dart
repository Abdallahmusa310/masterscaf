import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppVersionRepository {
  /// true ONLY when we are sure the installed app is older than the minimum.
  /// Any error / offline / timeout => false (never block on uncertainty).
  Future<bool> isUpdateRequired() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final raw = int.tryParse(info.buildNumber) ?? 0;
      if (raw == 0) return false;

      // split-per-abi adds 1000 / 2000 / 4000 to the pubspec build number.
      final myBuild = raw % 1000;

      final res = await Supabase.instance.client
          .rpc('app_min_build')
          .timeout(const Duration(seconds: 8));

      final minBuild = res is int ? res : int.tryParse('$res');
      if (minBuild == null) return false;

      debugPrint('VERSION GATE: build=$myBuild min=$minBuild');
      return myBuild < minBuild;
    } catch (e) {
      debugPrint('VERSION GATE ERROR: ${e.runtimeType} -> $e');
      return false;
    }
  }
}
