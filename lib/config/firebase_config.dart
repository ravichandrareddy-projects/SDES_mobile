import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized Firebase configuration for SDOES (Strict Discipline Obsessed EGO System).
///
/// Edit `c:\Users\Admin\Desktop\SDOES\sdes_firebase_config.json` and run
/// `.\apply_firebase_config.ps1` (which updates `assets/firebase_config.json`),
/// OR paste your Firebase Web App snippet directly inside the SDOES Cloud Login screen.
class SDESFirebaseConfig {
  final String apiKey;
  final String authDomain;
  final String projectId;
  final String storageBucket;
  final String messagingSenderId;
  final String appId;
  final String measurementId;
  final String analyticsApiSecret;
  final String googleWebClientId;

  const SDESFirebaseConfig({
    this.apiKey = '',
    this.authDomain = '',
    this.projectId = '',
    this.storageBucket = '',
    this.messagingSenderId = '',
    this.appId = '',
    this.measurementId = '',
    this.analyticsApiSecret = '',
    this.googleWebClientId = '',
  });

  bool get isConfigured =>
      apiKey.trim().isNotEmpty &&
      projectId.trim().isNotEmpty &&
      !apiKey.startsWith('YOUR_') &&
      !projectId.startsWith('YOUR_');

  Map<String, dynamic> toJson() => {
        'apiKey': apiKey,
        'authDomain': authDomain,
        'projectId': projectId,
        'storageBucket': storageBucket,
        'messagingSenderId': messagingSenderId,
        'appId': appId,
        'measurementId': measurementId,
        'analyticsApiSecret': analyticsApiSecret,
        'googleWebClientId': googleWebClientId,
      };

  factory SDESFirebaseConfig.fromJson(Map<String, dynamic> json) {
    return SDESFirebaseConfig(
      apiKey: (json['apiKey'] ?? '').toString().trim(),
      authDomain: (json['authDomain'] ?? '').toString().trim(),
      projectId: (json['projectId'] ?? '').toString().trim(),
      storageBucket: (json['storageBucket'] ?? '').toString().trim(),
      messagingSenderId: (json['messagingSenderId'] ?? '').toString().trim(),
      appId: (json['appId'] ?? '').toString().trim(),
      measurementId: (json['measurementId'] ?? '').toString().trim(),
      analyticsApiSecret: (json['analyticsApiSecret'] ?? '').toString().trim(),
      googleWebClientId: (json['googleWebClientId'] ?? '').toString().trim(),
    );
  }

  /// Parses raw JSON or a Firebase Console JS config snippet (`const firebaseConfig = { ... }`).
  static SDESFirebaseConfig? parseSnippet(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        final cfg = SDESFirebaseConfig.fromJson(decoded);
        if (cfg.isConfigured) return cfg;
      }
    } catch (_) {}

    String extract(String key) {
      final re = RegExp('["\']?$key["\']?\\s*:\\s*["\']([^"\']+)["\']');
      return re.firstMatch(trimmed)?.group(1)?.trim() ?? '';
    }

    final cfg = SDESFirebaseConfig(
      apiKey: extract('apiKey'),
      authDomain: extract('authDomain'),
      projectId: extract('projectId'),
      storageBucket: extract('storageBucket'),
      messagingSenderId: extract('messagingSenderId'),
      appId: extract('appId'),
      measurementId: extract('measurementId'),
      analyticsApiSecret: extract('analyticsApiSecret'),
      googleWebClientId: extract('googleWebClientId'),
    );
    return cfg.isConfigured ? cfg : null;
  }
}

class SDESFirebaseConfigStore {
  static const _runtimeKey = 'sdes_firebase_runtime_config_v1';
  static const masterConfigHintPath =
      r'C:\Users\Admin\Desktop\SDOES\sdes_firebase_config.json';

  static Future<SDESFirebaseConfig> loadEffective() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_runtimeKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final parsed = SDESFirebaseConfig.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (parsed.isConfigured) return parsed;
      }
    } catch (_) {}

    try {
      final assetStr = await rootBundle.loadString('assets/firebase_config.json');
      final decoded = jsonDecode(assetStr);
      if (decoded is Map<String, dynamic>) {
        return SDESFirebaseConfig.fromJson(decoded);
      }
    } catch (_) {}

    return const SDESFirebaseConfig();
  }

  static Future<void> saveRuntime(SDESFirebaseConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_runtimeKey, jsonEncode(config.toJson()));
  }

  static Future<void> clearRuntime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_runtimeKey);
  }
}
