import 'package:flutter_test/flutter_test.dart';
import 'package:sdes_companion/services/desktop_sync_service.dart';
import 'package:sdes_companion/services/ai_schedule_bridge.dart';
import 'package:sdes_companion/config/firebase_config.dart';
import 'package:sdes_companion/services/mobile_device_verifier.dart';

void main() {
  group('DesktopSyncService pairing parser', () {
    test('parses canonical sdes://pair URI', () {
      final creds = DesktopSyncService.parsePairingPayload(
        'sdes://pair?host=192.168.1.42&port=4721&token=tok_abc123&name=WorkLaptop',
      );
      expect(creds, isNotNull);
      expect(creds!.host, '192.168.1.42');
      expect(creds.port, 4721);
      expect(creds.token, 'tok_abc123');
      expect(creds.desktopName, 'WorkLaptop');
    });

    test('parses legacy http mobile-sync URI', () {
      final creds = DesktopSyncService.parsePairingPayload(
        'http://10.0.0.15:4721/api/mobile-sync?token=legacy_tok',
      );
      expect(creds, isNotNull);
      expect(creds!.host, '10.0.0.15');
      expect(creds.port, 4721);
      expect(creds.token, 'legacy_tok');
    });

    test('parses JSON payload', () {
      final creds = DesktopSyncService.parsePairingPayload(
        '{"ip":"192.168.0.9","port":4721,"token":"json_tok","name":"LinuxBox"}',
      );
      expect(creds, isNotNull);
      expect(creds!.host, '192.168.0.9');
      expect(creds.token, 'json_tok');
      expect(creds.desktopName, 'LinuxBox');
    });

    test('converts 24h Desktop time to 12h Mobile format', () {
      expect(DesktopSyncService.formatDesktopTimeTo12h('07:00'), '7:00 AM');
      expect(DesktopSyncService.formatDesktopTimeTo12h('19:30'), '7:30 PM');
      expect(DesktopSyncService.formatDesktopTimeTo12h('00:15'), '12:15 AM');
    });
  });

  group('AiScheduleBridge 5-LLM prompt and parser', () {
    test('includes 5 LLM options (ChatGPT, Gemini, Grok, Claude, Kimi)', () {
      final names = kExternalLlmOptions.map((e) => e.name).toList();
      expect(names, ['ChatGPT', 'Gemini', 'Grok', 'Claude', 'Kimi']);
    });

    test('master prompt includes indie budget note and SDES_SCHEDULE_V1 schema', () {
      final prompt = AiScheduleBridge.buildMasterPrompt(
        llmName: 'Kimi',
        selectedTopics: const ['Python', 'Core Java'],
        dailyHoursNote: '4 hours/day (2h morning, 2h evening)',
      );
      expect(prompt, contains('Kimi'));
      expect(prompt, contains('Strict Discipline Enforcement System'));
      expect(prompt, contains('SDES_SCHEDULE_V1'));
      expect(prompt, contains('Python, Core Java'));
      expect(prompt, contains('laptop_strict'));

      final mobileOnlyPrompt = AiScheduleBridge.buildMasterPrompt(
        llmName: 'ChatGPT',
        mobileApps: const ['Instagram (com.instagram.android)'],
        mobileOnly: true,
      );
      expect(mobileOnlyPrompt, contains('MOBILE-ONLY'));
      expect(mobileOnlyPrompt, contains('mobile_allowed'));
      expect(mobileOnlyPrompt, isNot(contains('laptop_strict')));
    });

    test('extracts SDES_SCHEDULE_V1 JSON wrapped in conversational prose', () {
      const sampleReply = '''
Sure! Here is Plan A tailored for your Python & Core Java prep:

```json
{
  "schema": "SDES_SCHEDULE_V1",
  "plan_name": "Python + Core Java Split",
  "blocks": [
    {
      "task_name": "Python Core & Practice",
      "start_time": "07:00",
      "end_time": "09:00",
      "category": "Coding",
      "device_mode": "laptop_strict",
      "allowed_apps": ["vscode", "terminal"],
      "allowed_websites": ["w3schools.com", "docs.python.org", "youtube.com/results?search_query=python"],
      "allowed_files": ["python_notes.pdf", "*.py"],
      "mobile_allowed_apps": ["com.should.be.stripped"],
      "subtasks": ["Functions", "OOP"]
    },
    {
      "task_name": "Core Java Revision",
      "start_time": "19:00",
      "end_time": "21:00",
      "category": "Learning",
      "device_mode": "both",
      "allowed_apps": ["intellij", "chrome"],
      "allowed_websites": ["dev.java"],
      "allowed_files": ["java_cheatsheet.pdf"],
      "mobile_allowed_apps": ["com.anki.droid"]
    }
  ]
}
```
Hope this helps!
''';

      final parsed = AiScheduleBridge.parsePastedSchedule(sampleReply);
      expect(parsed.error, isNull);
      expect(parsed.plans.length, 1);
      final plan = parsed.plans.first;
      expect(plan.planName, 'Python + Core Java Split');
      expect(plan.blocks.length, 2);

      final b0 = plan.blocks[0];
      expect(b0.isLaptopStrict, isTrue);
      expect(b0.mobileAllowedApps, isEmpty);
      expect(b0.allowedWebsites, contains('w3schools.com'));
      expect(b0.allowedApps, contains('vscode'));

      final b1 = plan.blocks[1];
      expect(b1.isLaptopStrict, isFalse);
      expect(b1.mobileAllowedApps, ['com.anki.droid']);
    });
  });

  group('Firebase config & genuine mobile verifier', () {
    test('parses Firebase Console JS snippet cleanly', () {
      const snippet = '''
        const firebaseConfig = {
          apiKey: "AIzaSyTestKey123",
          authDomain: "sdes-demo.firebaseapp.com",
          projectId: "sdes-demo",
          measurementId: "G-TEST12345"
        };
      ''';
      final cfg = SDESFirebaseConfig.parseSnippet(snippet);
      expect(cfg, isNotNull);
      expect(cfg!.isConfigured, isTrue);
      expect(cfg.apiKey, 'AIzaSyTestKey123');
      expect(cfg.projectId, 'sdes-demo');
      expect(cfg.measurementId, 'G-TEST12345');
    });

    test('verifies physical Android phone and rejects emulators/non-mobile peers', () {
      final realPhone = MobileDeviceVerifier.evaluateFromRaw({
        'platform': 'android',
        'deviceType': 'mobile',
        'manufacturer': 'motorola',
        'brand': 'motorola',
        'model': 'motorola edge 60 fusion',
        'device': 'scout',
        'hardware': 'qcom',
        'sdkInt': 37,
        'isPhysicalDevice': true,
        'hasTouchscreen': true,
        'hasTelephony': true,
        'hasAccessibilityBlocker': true,
        'fingerprintHash': 'abcdef0123456789abcdef',
      });
      expect(realPhone.verified, isTrue);
      expect(realPhone.trustScore, greaterThanOrEqualTo(90));

      final emulator = MobileDeviceVerifier.evaluateFromRaw({
        'platform': 'android',
        'deviceType': 'mobile',
        'manufacturer': 'Google',
        'model': 'sdk_gphone64_x86_64',
        'hardware': 'ranchu',
        'sdkInt': 35,
        'isPhysicalDevice': false,
        'hasTouchscreen': true,
        'fingerprintHash': '1234567890abcdef',
      });
      expect(emulator.verified, isFalse);

      final desktopSpoof = MobileDeviceVerifier.evaluateFromRaw({
        'platform': 'windows',
        'deviceType': 'desktop',
        'isPhysicalDevice': true,
      });
      expect(desktopSpoof.verified, isFalse);
    });
  });
}
