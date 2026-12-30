import 'dart:io' show Platform;
import 'package:flutter/services.dart';

/// Genuine Android Mobile Hardware Attestation & Anti-Spoofing Verifier.
///
/// Proves to SDOES Desktop (over Cloud Sync or LAN) that this companion is a
/// genuine physical Android phone rather than a desktop browser or emulator.
class MobileDeviceAttestation {
  final String deviceType;
  final String platform;
  final String manufacturer;
  final String brand;
  final String model;
  final String device;
  final String hardware;
  final int sdkInt;
  final bool isPhysicalDevice;
  final bool hasTouchscreen;
  final bool hasTelephony;
  final bool hasAccessibilityBlocker;
  final String fingerprintHash;
  final int trustScore;
  final bool verified;
  final String summaryLabel;

  const MobileDeviceAttestation({
    required this.deviceType,
    required this.platform,
    required this.manufacturer,
    required this.brand,
    required this.model,
    required this.device,
    required this.hardware,
    required this.sdkInt,
    required this.isPhysicalDevice,
    required this.hasTouchscreen,
    required this.hasTelephony,
    required this.hasAccessibilityBlocker,
    required this.fingerprintHash,
    required this.trustScore,
    required this.verified,
    required this.summaryLabel,
  });

  String get displayName {
    final combined = '$manufacturer $model'.trim();
    return combined.isNotEmpty ? combined : 'Android Phone';
  }

  Map<String, dynamic> toJson() => {
        'deviceType': deviceType,
        'platform': platform,
        'manufacturer': manufacturer,
        'brand': brand,
        'model': model,
        'device': device,
        'hardware': hardware,
        'sdkInt': sdkInt,
        'isPhysicalDevice': isPhysicalDevice,
        'hasTouchscreen': hasTouchscreen,
        'hasTelephony': hasTelephony,
        'hasAccessibilityBlocker': hasAccessibilityBlocker,
        'fingerprintHash': fingerprintHash,
        'trustScore': trustScore,
        'verified': verified,
      };
}

class MobileDeviceVerifier {
  static const _channel = MethodChannel('com.sdes.focus/permissions');

  static MobileDeviceAttestation evaluateFromRaw(Map<String, dynamic> raw) {
    final platform = (raw['platform'] ?? 'unknown').toString().toLowerCase();
    final deviceType = (raw['deviceType'] ?? 'unknown').toString().toLowerCase();
    final manufacturer = (raw['manufacturer'] ?? '').toString().trim();
    final brand = (raw['brand'] ?? '').toString().trim();
    final model = (raw['model'] ?? '').toString().trim();
    final device = (raw['device'] ?? '').toString().trim();
    final hardware = (raw['hardware'] ?? '').toString().trim();
    final sdkInt = (raw['sdkInt'] is num) ? (raw['sdkInt'] as num).toInt() : 0;
    final isPhysical = raw['isPhysicalDevice'] == true;
    final hasTouch = raw['hasTouchscreen'] == true;
    final hasTel = raw['hasTelephony'] == true;
    final hasA11y = raw['hasAccessibilityBlocker'] == true;
    final fpHash = (raw['fingerprintHash'] ?? '').toString().trim();

    final combined = '$manufacturer $brand $model $device $hardware'.toLowerCase();
    final emulatorFlag = !isPhysical ||
        combined.contains('goldfish') ||
        combined.contains('ranchu') ||
        combined.contains('emulator') ||
        combined.contains('sdk_gphone') ||
        combined.contains('genymotion') ||
        combined.contains('vbox');

    int score = 0;
    if (platform == 'android' && deviceType == 'mobile') score += 20;
    if (isPhysical && !emulatorFlag) score += 35;
    if (hasTouch) score += 15;
    if (sdkInt >= 24) score += 10;
    if (fpHash.length >= 12) score += 10;
    if (hasTel) score += 5;
    if (hasA11y) score += 5;

    final verified =
        platform == 'android' && deviceType == 'mobile' && !emulatorFlag && hasTouch && score >= 70;

    final label = verified
        ? 'Verified Physical Android Phone ($score/100)'
        : (emulatorFlag
            ? 'Emulator / Unverified Hardware ($score/100)'
            : 'Non-Mobile Device ($score/100)');

    return MobileDeviceAttestation(
      deviceType: deviceType,
      platform: platform,
      manufacturer: manufacturer,
      brand: brand,
      model: model,
      device: device,
      hardware: hardware,
      sdkInt: sdkInt,
      isPhysicalDevice: isPhysical && !emulatorFlag,
      hasTouchscreen: hasTouch,
      hasTelephony: hasTel,
      hasAccessibilityBlocker: hasA11y,
      fingerprintHash: fpHash,
      trustScore: score,
      verified: verified,
      summaryLabel: label,
    );
  }

  static Future<MobileDeviceAttestation> verifyThisDevice() async {
    if (!Platform.isAndroid) {
      return evaluateFromRaw({
        'platform': Platform.operatingSystem,
        'deviceType': 'non_mobile',
        'isPhysicalDevice': false,
      });
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getDeviceAttestation');
      if (res != null) {
        return evaluateFromRaw(res);
      }
    } catch (_) {}

    return evaluateFromRaw({
      'platform': 'android',
      'deviceType': 'mobile',
      'manufacturer': 'Android',
      'model': 'Device',
      'sdkInt': 30,
      'isPhysicalDevice': false,
      'hasTouchscreen': true,
      'fingerprintHash': '',
    });
  }
}
