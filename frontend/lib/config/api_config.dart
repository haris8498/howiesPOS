import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _definedBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _definedSocketUrl = String.fromEnvironment('SOCKET_BASE_URL');

  // Local Backend:
  static const String localBaseUrl = 'http://localhost:3000/api';
  static const String localSocketUrl = 'http://localhost:3000';

  // Real Online Backend (Contabo VPS - HTTPS):
  static const String onlineBaseUrl = 'https://213-199-57-65.sslip.io/api';
  static const String onlineSocketUrl = 'https://213-199-57-65.sslip.io';

  /// The base URL for REST API endpoints.
  /// Connected to Real Online Backend (http://213.199.57.65/api)
  static String get baseUrl {
    if (_definedBaseUrl.isNotEmpty) {
      return _definedBaseUrl;
    }
    // Real online VPS backend (Active):
    return onlineBaseUrl;
    // Local offline backend (Commented):
    // return localBaseUrl;
  }

  /// The base URL for WebSocket / Socket.IO connections.
  /// Connected to Real Online Backend (http://213.199.57.65)
  static String get socketUrl {
    if (_definedSocketUrl.isNotEmpty) {
      return _definedSocketUrl;
    }
    // Real online VPS backend (Active):
    return onlineSocketUrl;
    // Local offline backend (Commented):
    // return localSocketUrl;
  }

  /// Default network timeout duration (120s to accommodate initial full-catalog base64 download)
  static const Duration requestTimeout = Duration(seconds: 120);
  static const Duration connectTimeout = Duration(seconds: 15);

  /// Helper to get target URL for different environments
  static String getBaseUrlForEnvironment({String env = 'dev'}) {
    switch (env.toLowerCase()) {
      case 'local':
        return 'http://localhost:3000/api';
      case 'android_emulator':
        return 'http://10.0.2.2:3000/api';
      case 'prod':
      case 'production':
      case 'staging':
      case 'dev':
      default:
        return baseUrl;
    }
  }
}
