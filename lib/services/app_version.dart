import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppVersion {
  const AppVersion._();

  static Future<String> read() async {
    try {
      final info =
          await PackageInfo.fromPlatform().timeout(const Duration(seconds: 2));
      return info.version;
    } catch (error) {
      debugPrint('[AppVersion] Package metadata unavailable: $error');
      return 'unknown';
    }
  }
}
