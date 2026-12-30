import 'package:flutter/material.dart';
import '../theme/sdes_theme.dart';

class MobileTutorialStep {
  final String id;
  final String title;
  final String description;
  final String? targetId;
  final int? tabIndex;
  final bool allowTargetInteraction;
  final String? interactiveHint;
  final String? actionId;
  final double padding;

  const MobileTutorialStep({
    required this.id,
    required this.title,
    required this.description,
    this.targetId,
    this.tabIndex,
    this.allowTargetInteraction = false,
    this.interactiveHint,
    this.actionId,
    this.padding = 8,
  });
}

class MobileTutorialFlow {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String estimatedTime;
  final Color accentColor;
  final List<MobileTutorialStep> steps;

  const MobileTutorialFlow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.estimatedTime,
    required this.accentColor,
    required this.steps,
  });
}

class MobileContextualPrompt {
  final int tabIndex;
  final String flowId;
  final String title;
  final String summary;

  const MobileContextualPrompt({
    required this.tabIndex,
    required this.flowId,
    required this.title,
    required this.summary,
  });
}

const List<MobileTutorialFlow> kMobileTutorialFlows = [
  MobileTutorialFlow(
    id: 'welcome',
    title: 'Complete Mobile Walkthrough',
    subtitle: 'Focus timer, AI schedule coach, quick templates, App Shield permissions, and device sync.',
    category: 'Getting Started',
    estimatedTime: '1 min',
    accentColor: Color(0xFF2563EB),
    steps: [
      MobileTutorialStep(
        id: 'm-welcome-mode',
        title: 'Device Mode & Sync',
        description: 'Shows whether SDOES runs in Mobile-Only mode or pairs with your laptop via LAN or Cloud.',
        targetId: 'today_mode_pill',
        tabIndex: 0,
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'm-welcome-timer',
        title: 'Focus & Block Timer',
        description: 'Start or pause your active study block with live countdown and blocked app protection.',
        targetId: 'today_timer_card',
        tabIndex: 0,
        padding: 8,
      ),
      MobileTutorialStep(
        id: 'm-welcome-ai',
        title: 'Free 5-LLM AI Coach',
        description: 'Open ChatGPT, Gemini, Grok, Claude, or Kimi with your installed apps ready to build a strict plan.',
        targetId: 'today_ai_card',
        tabIndex: 0,
        allowTargetInteraction: true,
        interactiveHint: 'Tap this card to preview AI Coach, or press Next →',
        actionId: 'opened_ai_sheet',
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'm-welcome-schedule',
        title: 'Plan Your Day',
        description: 'Create daily study sessions, review blocked apps, or add 1-tap Quick Templates below.',
        targetId: 'schedule_rules_card',
        tabIndex: 1,
        padding: 8,
      ),
      MobileTutorialStep(
        id: 'm-welcome-shield',
        title: 'Shield & Permissions',
        description: 'Enable Usage Access and Display Over Apps so distractions lock cleanly during active focus.',
        targetId: 'shield_permissions_card',
        tabIndex: 2,
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'm-welcome-more',
        title: 'Sync, Alerts & Tutorials',
        description: 'Manage laptop sync, controlled breaks, and alarms here, or tap ? anytime to replay tutorials.',
        targetId: 'more_tutorials_tile',
        tabIndex: 3,
        padding: 6,
      ),
    ],
  ),
  MobileTutorialFlow(
    id: 'focus_and_shield',
    title: 'Focus Timer & App Shield',
    subtitle: 'Set up Strict Whitelist mode, per-app focus rules, and the 2 required permissions.',
    category: 'Shield & Blocking',
    estimatedTime: '1 min',
    accentColor: SDESColors.crimson,
    steps: [
      MobileTutorialStep(
        id: 'shield-perms',
        title: 'Essential Shield Permissions',
        description: 'Grant Usage Access and Display Over Apps in 2 taps so blocked apps lock cleanly.',
        targetId: 'shield_permissions_card',
        tabIndex: 2,
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'shield-strict',
        title: 'Strict Whitelist Mode',
        description: 'Blocks every distraction during focus except essential apps you explicitly allow.',
        targetId: 'shield_strict_card',
        tabIndex: 2,
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'shield-home-cta',
        title: 'Start From Home Timer',
        description: 'Press Block Now on your scheduled session whenever you are ready to enforce focus.',
        targetId: 'today_timer_card',
        tabIndex: 0,
        padding: 8,
      ),
    ],
  ),
  MobileTutorialFlow(
    id: 'schedule_and_ai',
    title: 'Schedules & 5-LLM AI Coach',
    subtitle: 'Build sessions manually, tap quick templates, or paste multi-plan AI schedules.',
    category: 'Planning',
    estimatedTime: '1 min',
    accentColor: Color(0xFF0D9488),
    steps: [
      MobileTutorialStep(
        id: 'plan-ai',
        title: 'Plan Today with Free AI',
        description: 'Copies a prompt with your installed apps to ChatGPT, Gemini, Grok, Claude, or Kimi.',
        targetId: 'today_ai_card',
        tabIndex: 0,
        allowTargetInteraction: true,
        interactiveHint: 'Tap to open AI Coach, or press Next →',
        actionId: 'opened_ai_sheet',
        padding: 6,
      ),
      MobileTutorialStep(
        id: 'plan-rules',
        title: 'Create Scheduled Sessions',
        description: 'Manage blocked apps and build custom blocks with Mobile-OK or Laptop-Strict rules.',
        targetId: 'schedule_rules_card',
        tabIndex: 1,
        padding: 8,
      ),
      MobileTutorialStep(
        id: 'plan-templates',
        title: '1-Tap Quick Templates',
        description: 'Tap + on any routine preset to add an instant study block to today’s schedule.',
        targetId: 'schedule_templates_card',
        tabIndex: 1,
        allowTargetInteraction: true,
        interactiveHint: 'Try tapping + on a template, or press Next →',
        actionId: 'added_quick_template',
        padding: 8,
      ),
    ],
  ),
  MobileTutorialFlow(
    id: 'sync_and_recovery',
    title: 'Device Sync, Breaks & Alerts',
    subtitle: 'Switch Mobile-Only vs Laptop+Extension sync, breaks, reminders, and TTS voice alerts.',
    category: 'Devices & Recovery',
    estimatedTime: '1 min',
    accentColor: SDESColors.cyan,
    steps: [
      MobileTutorialStep(
        id: 'sync-mode',
        title: 'Mobile-Only or Laptop Sync',
        description: 'Connect your PC over Wi-Fi LAN or Gmail Cloud, or stay standalone in Mobile-Only mode.',
        targetId: 'more_ecosystem_card',
        tabIndex: 3,
        padding: 8,
      ),
      MobileTutorialStep(
        id: 'sync-alerts',
        title: 'Controlled Breaks & Alarms',
        description: 'Configure timed recovery breaks, wake-up TTS voice alarms, and lockscreen alert styles.',
        targetId: 'more_alerts_section',
        tabIndex: 3,
        padding: 8,
      ),
    ],
  ),
];

const Map<int, MobileContextualPrompt> kMobileContextualPrompts = {
  1: MobileContextualPrompt(
    tabIndex: 1,
    flowId: 'schedule_and_ai',
    title: 'Plan Your Day',
    summary: 'Quick 3-step guide to AI schedules, custom blocks, and 1-tap templates.',
  ),
  2: MobileContextualPrompt(
    tabIndex: 2,
    flowId: 'focus_and_shield',
    title: 'Configure App Shield',
    summary: 'Learn Strict Whitelist mode and verify the 2 blocking permissions.',
  ),
  3: MobileContextualPrompt(
    tabIndex: 3,
    flowId: 'sync_and_recovery',
    title: 'Device Sync & Alerts',
    summary: 'Switch Mobile-Only / Laptop sync and manage breaks and voice alerts.',
  ),
};
