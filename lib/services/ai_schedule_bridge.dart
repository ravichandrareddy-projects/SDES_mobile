import 'dart:convert';
import 'package:flutter/material.dart';

class ExternalLlmOption {
  final String id;
  final String name;
  final String badge;
  final String tagline;
  final String url;
  final Color accent;

  const ExternalLlmOption({
    required this.id,
    required this.name,
    required this.badge,
    required this.tagline,
    required this.url,
    required this.accent,
  });
}

const List<ExternalLlmOption> kExternalLlmOptions = [
  ExternalLlmOption(
    id: 'chatgpt',
    name: 'ChatGPT',
    badge: 'GPT',
    tagline: 'OpenAI • structured schedules',
    url: 'https://chatgpt.com/',
    accent: Color(0xFF10A37F),
  ),
  ExternalLlmOption(
    id: 'gemini',
    name: 'Gemini',
    badge: 'GEM',
    tagline: 'Google • study & YouTube guides',
    url: 'https://gemini.google.com/app',
    accent: Color(0xFF38BDF8),
  ),
  ExternalLlmOption(
    id: 'grok',
    name: 'Grok',
    badge: 'GRK',
    tagline: 'xAI • direct discipline plans',
    url: 'https://grok.com/',
    accent: Color(0xFFE2E8F0),
  ),
  ExternalLlmOption(
    id: 'claude',
    name: 'Claude',
    badge: 'CLD',
    tagline: 'Anthropic • crisp JSON schemas',
    url: 'https://claude.ai/new',
    accent: Color(0xFFF59E0B),
  ),
  ExternalLlmOption(
    id: 'kimi',
    name: 'Kimi',
    badge: 'KMI',
    tagline: 'Moonshot • deep study roadmaps',
    url: 'https://www.kimi.com/',
    accent: Color(0xFFA855F7),
  ),
];

const List<String> kQuickGoalTopics = [
  'Python',
  'Generative AI',
  'Core Java',
  'DSA & LeetCode',
  'Web Dev',
  'System Design',
  'Exam Prep',
  'Deep Reading',
];

class ParsedAiBlock {
  final String taskName;
  final String startTime24h;
  final String endTime24h;
  final String category;
  final String deviceMode; // laptop_strict | mobile_allowed | both
  final List<String> allowedApps;
  final List<String> allowedWebsites;
  final List<String> allowedFiles;
  final List<String> mobileAllowedApps;
  final List<String> subtasks;

  const ParsedAiBlock({
    required this.taskName,
    required this.startTime24h,
    required this.endTime24h,
    required this.category,
    required this.deviceMode,
    this.allowedApps = const [],
    this.allowedWebsites = const [],
    this.allowedFiles = const [],
    this.mobileAllowedApps = const [],
    this.subtasks = const [],
  });

  bool get isLaptopStrict => deviceMode == 'laptop_strict';

  Map<String, dynamic> toDesktopJson() => {
        'task_name': taskName,
        'start_time': startTime24h,
        'end_time': endTime24h,
        'device_mode': deviceMode,
        'allowed_apps': allowedApps,
        'allowed_websites': allowedWebsites,
        'allowed_files': allowedFiles,
        'mobile_allowed_apps': mobileAllowedApps,
      };
}

class ParsedAiPlan {
  final String planName;
  final List<ParsedAiBlock> blocks;

  const ParsedAiPlan({required this.planName, required this.blocks});
}

class AiBridgeParseResult {
  final List<ParsedAiPlan> plans;
  final String? error;

  const AiBridgeParseResult({required this.plans, this.error});
}

class AiScheduleBridge {
  static String buildMasterPrompt({
    required String llmName,
    List<String> selectedTopics = const [],
    String dailyHoursNote = '',
    String customNote = '',
    List<String> desktopApps = const [],
    List<String> mobileApps = const [],
    bool mobileOnly = false,
  }) {
    final lines = <String>[];
    if (selectedTopics.isNotEmpty) {
      lines.add('- Topics I want to prepare: ${selectedTopics.join(', ')}');
    }
    if (dailyHoursNote.trim().isNotEmpty) {
      lines.add('- My available time: ${dailyHoursNote.trim()}');
    }
    if (customNote.trim().isNotEmpty) {
      lines.add('- Extra notes: ${customNote.trim()}');
    }

    final contextSection = lines.isNotEmpty
        ? '\nOptional notes the user already provided:\n${lines.join('\n')}\n(Still ask any missing questions about their daily routine and exact time slots before building plans.)\n'
        : '\nThe user has NOT provided their routine or goals yet — start STEP 1 right now!\n';

    final invLines = <String>[
      if (!mobileOnly) '- Default SDOES Browser: Google Chrome (chrome.exe / google-chrome)',
      if (!mobileOnly && desktopApps.isNotEmpty)
        '- Desktop Installed Apps (${desktopApps.length}): ${desktopApps.take(80).join(', ')}',
      if (mobileApps.isNotEmpty)
        '- Mobile Downloaded Apps (${mobileApps.length}): ${mobileApps.take(80).join(', ')}',
    ];
    final inventorySection = mobileOnly
        ? '\nMOBILE-ONLY DEVICE APP INVENTORY (user selected Mobile Only — NO laptop constraints! Choose mobile_allowed_apps ONLY from these real phone apps; SDOES will block every other app on the phone):\n${invLines.join('\n')}\n'
        : '\nCONNECTED DEVICE APP INVENTORY (choose allowed_apps and mobile_allowed_apps ONLY from these real installed apps — everything else will be strictly blocked by SDOES):\n${invLines.join('\n')}\n';

    final step1DeviceQuestion = mobileOnly
        ? '  3. Which phone study/utility apps I need open during each block (SDOES will block all distracting apps on my phone automatically — I am in Mobile-Only Mode, so no laptop blocks)'
        : '  3. Which sessions require my laptop (where SDOES should STRICTLY lock my phone) vs. which sessions allow mobile study';

    final step1Confirm = mobileOnly
        ? 'confirm you received my Android Mobile downloaded apps list (Mobile-Only Mode — no laptop constraints)'
        : 'confirm you received my connected Laptop + Mobile installed apps list';

    final schemaModeRule = mobileOnly
        ? '- User is in MOBILE-ONLY mode: set "device_mode" to "mobile_allowed" for study blocks (or "both" for breaks), keep "allowed_apps": [], and pick ONLY real phone package names from the Mobile Downloaded Apps inventory for "mobile_allowed_apps".'
        : '- Keep Google Chrome as the default browser when web docs/tutorials are needed.\n- Set "device_mode" to "laptop_strict" whenever the block is laptop-only (keep "mobile_allowed_apps": [] so the phone stays strictly locked), "mobile_allowed" for phone study, or "both".';

    return '''
You are acting as the AI Schedule Coach for the SDOES (Strict Discipline Obsessed EGO System) app.

Why I am here:
SDOES is an indie focus & distraction-blocking app that does not bundle a paid AI API yet due to budget constraints, so it redirected me here and I chose $llmName as my core planner.

CRITICAL RULE FOR YOUR FIRST REPLY:
- Do NOT generate a schedule and do NOT output any JSON yet!
- First, greet me briefly, $step1Confirm, and IMMEDIATELY ask me:
  1. What subjects, skills, or work I want to focus on today/this week
  2. My daily routine & exact available time slots (morning, afternoon, evening, breaks)
$step1DeviceQuestion
- Wait for my answers before proposing any schedule.

STEP 2 — Propose 2 to 3 Different Plans (only AFTER I answer):
- Give me 2 to 3 distinct schedule options in plain, readable text so I can compare, tweak, and pick my favorite plan.

STEP 3 — Final SDOES Import JSON (only AFTER I pick a plan):
- Once I choose a plan, output ONE fenced ```json block matching this exact field schema (replace all <placeholders> with my real plan and pick exact app names from my inventory below):

```json
{
  "schema": "SDES_SCHEDULE_V1",
  "plan_name": "<chosen plan name>",
  "blocks": [
    {
      "task_name": "<block title>",
      "start_time": "HH:mm",
      "end_time": "HH:mm",
      "category": "<Deep Work | Coding | Learning | Review | Break>",
      "device_mode": "${mobileOnly ? 'mobile_allowed' : '<laptop_strict | mobile_allowed | both>'}",
      "allowed_apps": ${mobileOnly ? '[]' : '["<pick exact desktop apps from inventory>"]'},
      "allowed_websites": ["<only domains or URLs needed for this block>"],
      "allowed_files": ["<only file names, extensions, or folders needed>"],
      "mobile_allowed_apps": ["<exact mobile package names from inventory, or [] to lock all phone distractions>"],
      "subtasks": ["<short milestone 1>", "<short milestone 2>"]
    }
  ]
}
```

Schema rules for Step 3:
- Use 24-hour "HH:mm" for "start_time" and "end_time".
$schemaModeRule
- Pick ONLY the exact apps from the inventory below — SDOES blocks every other distracting app automatically.
$inventorySection$contextSection''';
  }

  static String _normalizeTime24h(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    final m24 = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(s);
    if (m24 != null) {
      final h = int.parse(m24.group(1)!).clamp(0, 23);
      final m = int.parse(m24.group(2)!).clamp(0, 59);
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }
    final m12 = RegExp(r'^(\d{1,2}):(\d{2})\s*(am|pm)$', caseSensitive: false).firstMatch(s);
    if (m12 != null) {
      var h = int.parse(m12.group(1)!);
      final m = int.parse(m12.group(2)!).clamp(0, 59);
      final ampm = m12.group(3)!.toLowerCase();
      if (ampm == 'pm' && h < 12) h += 12;
      if (ampm == 'am' && h == 12) h = 0;
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }
    return '09:00';
  }

  static String _normalizeDeviceMode(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase();
    if (s == 'laptop_strict' ||
        s == 'laptop-strict' ||
        s == 'laptop' ||
        s == 'desktop_only' ||
        s == 'desktop_strict') {
      return 'laptop_strict';
    }
    if (s == 'mobile_allowed' || s == 'mobile-allowed' || s == 'mobile' || s == 'mobile_ok') {
      return 'mobile_allowed';
    }
    return 'both';
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
  }

  static ParsedAiBlock? _parseBlock(Map<String, dynamic> m) {
    final title = (m['task_name'] ?? m['taskName'] ?? m['title'] ?? '').toString().trim();
    if (title.isEmpty) return null;
    final mode = _normalizeDeviceMode(m['device_mode'] ?? m['deviceMode']);
    return ParsedAiBlock(
      taskName: title,
      startTime24h: _normalizeTime24h(m['start_time'] ?? m['startTime'] ?? '09:00'),
      endTime24h: _normalizeTime24h(m['end_time'] ?? m['endTime'] ?? '10:00'),
      category: (m['category'] ?? 'Deep Work').toString().trim().isEmpty
          ? 'Deep Work'
          : (m['category'] ?? 'Deep Work').toString().trim(),
      deviceMode: mode,
      allowedApps: _stringList(m['allowed_apps'] ?? m['allowedApps'] ?? m['permitted_apps']),
      allowedWebsites:
          _stringList(m['allowed_websites'] ?? m['allowedWebsites'] ?? m['permitted_urls']),
      allowedFiles: _stringList(m['allowed_files'] ?? m['allowedFiles']),
      mobileAllowedApps:
          mode == 'laptop_strict' ? const [] : _stringList(m['mobile_allowed_apps'] ?? m['mobileAllowedApps']),
      subtasks: _stringList(m['subtasks'] ?? m['tasks']),
    );
  }

  static dynamic _tryDecode(String raw) {
    try {
      return jsonDecode(raw);
    } catch (_) {
      try {
        final cleaned = raw.replaceAll(RegExp(r',\s*([}\]])'), r'$1');
        return jsonDecode(cleaned);
      } catch (_) {
        return null;
      }
    }
  }

  /// Fault-tolerant parser for pasted LLM responses (with or without prose/markdown fences).
  static AiBridgeParseResult parsePastedSchedule(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) {
      return const AiBridgeParseResult(
        plans: [],
        error: 'Paste the schedule JSON from your AI chat first.',
      );
    }

    final candidates = <String>[];
    final fenceRe = RegExp(r'```(?:json)?\s*([\s\S]*?)```', caseSensitive: false);
    for (final match in fenceRe.allMatches(text)) {
      final body = (match.group(1) ?? '').trim();
      if (body.isNotEmpty) candidates.add(body);
    }

    if (candidates.isEmpty) {
      final firstObj = text.indexOf('{');
      final lastObj = text.lastIndexOf('}');
      if (firstObj != -1 && lastObj > firstObj) {
        candidates.add(text.substring(firstObj, lastObj + 1));
      } else {
        final firstArr = text.indexOf('[');
        final lastArr = text.lastIndexOf(']');
        if (firstArr != -1 && lastArr > firstArr) {
          candidates.add(text.substring(firstArr, lastArr + 1));
        }
      }
    }

    final plans = <ParsedAiPlan>[];
    for (final cand in candidates) {
      final decoded = _tryDecode(cand);
      if (decoded is List) {
        final blocks = decoded
            .whereType<Map>()
            .map((e) => _parseBlock(Map<String, dynamic>.from(e)))
            .whereType<ParsedAiBlock>()
            .toList();
        if (blocks.isNotEmpty) {
          plans.add(ParsedAiPlan(planName: 'AI Plan ${plans.length + 1}', blocks: blocks));
        }
      } else if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        if (map['plans'] is List) {
          final list = map['plans'] as List;
          for (var i = 0; i < list.length; i++) {
            if (list[i] is! Map) continue;
            final pm = Map<String, dynamic>.from(list[i] as Map);
            if (pm['blocks'] is! List) continue;
            final blocks = (pm['blocks'] as List)
                .whereType<Map>()
                .map((e) => _parseBlock(Map<String, dynamic>.from(e)))
                .whereType<ParsedAiBlock>()
                .toList();
            if (blocks.isNotEmpty) {
              plans.add(ParsedAiPlan(
                planName: (pm['plan_name'] ?? pm['name'] ?? 'Plan ${i + 1}').toString(),
                blocks: blocks,
              ));
            }
          }
        } else if (map['blocks'] is List) {
          final blocks = (map['blocks'] as List)
              .whereType<Map>()
              .map((e) => _parseBlock(Map<String, dynamic>.from(e)))
              .whereType<ParsedAiBlock>()
              .toList();
          if (blocks.isNotEmpty) {
            plans.add(ParsedAiPlan(
              planName: (map['plan_name'] ?? map['name'] ?? 'AI Plan ${plans.length + 1}').toString(),
              blocks: blocks,
            ));
          }
        }
      }
    }

    if (plans.isEmpty) {
      return const AiBridgeParseResult(
        plans: [],
        error: 'Could not find a valid SDES_SCHEDULE_V1 JSON block. Ask your LLM for Step 3 JSON and paste it here.',
      );
    }

    return AiBridgeParseResult(plans: plans);
  }
}
