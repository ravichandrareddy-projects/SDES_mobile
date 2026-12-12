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
        ? '\nHere is what I already shared from SDES:\n${lines.join('\n')}\n'
        : '\n(I have not shared my daily routine yet — please start by asking me right away!)\n';

    return '''
You are acting as the official AI Schedule Planner for the SDES (Structured Daily Execution System) app.

Why I am here:
SDES is an indie focus & enforcement app that does not bundle a paid built-in AI API yet due to budget constraints, so it redirected me here and I chose $llmName as my main core LLM.

Please follow these 3 steps strictly:

STEP 1 — Quick Routine Discovery:
- If I haven't given you my full daily routine yet, IMMEDIATELY ask me:
  1. What subjects/skills/work I want to focus on (e.g., Python, Generative AI, Core Java, DSA, etc.)
  2. My available hours & slots (e.g., 4 hours/day: 2h morning + 2h evening)
  3. Which blocks require my laptop (so SDES will STRICTLY lock my mobile phone during those blocks) vs. which blocks allow mobile study.
- Wait for my reply if anything important is missing.

STEP 2 — Give Me 2 to 3 Different Schedule Plans:
- Once you know my routine, propose 2 to 3 different schedule plans (e.g., Plan A: Deep Focus, Plan B: Balanced Split, Plan C: Project-Heavy) so I can pick one or ask for adjustments.

STEP 3 — Final Copy-Paste SDES Enforcement JSON:
- When I pick a plan, output ONE clean fenced ```json block using this EXACT schema so SDES can block EVERYTHING except the whitelisted apps, websites, and files:

```json
{
  "schema": "SDES_SCHEDULE_V1",
  "plan_name": "My Focused Study Plan",
  "blocks": [
    {
      "task_name": "Python Core & Practice",
      "start_time": "07:00",
      "end_time": "09:00",
      "category": "Coding",
      "device_mode": "laptop_strict",
      "allowed_apps": ["vscode", "pycharm", "terminal", "chrome"],
      "allowed_websites": ["w3schools.com", "docs.python.org", "youtube.com/results?search_query=python"],
      "allowed_files": ["python_notes.pdf", "*.py"],
      "mobile_allowed_apps": [],
      "subtasks": ["Review functions & OOP", "Solve 3 practice problems"]
    }
  ]
}
```

STRICT RULES:
- Use 24-hour "HH:mm" for "start_time" and "end_time".
- Set "device_mode" to "laptop_strict" when I am coding/working on my laptop (mobile phone is NOT allowed — keep "mobile_allowed_apps": []), "mobile_allowed" when mobile study is ok, or "both".
- Include realistic "allowed_apps", "allowed_websites", and "allowed_files" for EVERY block so SDES blocks all distractions automatically.
$contextSection''';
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
