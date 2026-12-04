import 'package:flutter/foundation.dart';

/// Where the FINDRIVE API lives.
///
/// Override with `--dart-define=API_BASE_URL=http://192.168.0.10:3000`
/// (needed on a physical phone). Defaults to the json-server mock: the
/// Android emulator reaches the host machine through 10.0.2.2.
abstract final class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static const Duration timeout = Duration(seconds: 10);
}
