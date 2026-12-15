import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tutorial_provider.dart';
import 'app_restrictions_screen.dart';
import 'schedule_detail_screen.dart';
import 'ai_schedule_bridge_sheet.dart';

/// Clean, calm Scheduled Sessions screen with blocked-app summary, 1-tap New Session,
/// AI Schedule Coach, active blocks, and 1-tap quick templates.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  static const _quickIdeas = [
    (
      title: 'Morning Deep Work',
      start: '7:00 AM',
      end: '9:00 AM',
      category: 'Deep Work',
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFEA580C),
    ),
    (
      title: 'Afternoon Sprint',
      start: '2:00 PM',
      end: '4:00 PM',
      category: 'Coding',
      icon: Icons.bolt_rounded,
      color: Color(0xFF5B21B6),
    ),
    (
      title: 'Evening Revision',
      start: '7:00 PM',
      end: '8:30 PM',
      category: 'Learning',
      icon: Icons.menu_book_rounded,
      color: Color(0xFF0D9488),
    ),
    (
      title: 'Night Focus Shield',
      start: '10:00 PM',
      end: '11:30 PM',
      category: 'Review',
      icon: Icons.nightlight_round,
      color: Color(0xFF4338CA),
    ),
  ];

  bool _isSessionActive(ScheduleBlock b) {
    try {
      final fmt = DateFormat('h:mm a');
      final now = DateTime.now();
      final start = fmt.parse(b.startTime);
      final end = fmt.parse(b.endTime);
      final startDt = DateTime(now.year, now.month, now.day, start.hour, start.minute);
      final endDt = DateTime(now.year, now.month, now.day, end.hour, end.minute);
      return !now.isBefore(startDt) && now.isBefore(endDt);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ScheduleProvider, SettingsProvider>(
      builder: (context, schedule, settings, _) {
        final blocks = schedule.blocks;
        final blockedCount = settings.activeBlockedPackages.length;
        final tutorial = context.read<TutorialProvider>();

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Curved Signature SDES Header
                Container(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    MediaQuery.of(context).padding.top + 16,
                    22,
                    36,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF3B1D8C), Color(0xFF5B21B6), Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scheduled Sessions',
                        style: SDESFonts.display(
                          size: 27,
                          weight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Automatic app-blocking blocks synced with your daily routine',
                        style: SDESFonts.body(size: 12.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                // Main Active Controls Card
                Transform.translate(
                  offset: const Offset(0, -20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: GlassCard(
                      key: tutorial.keyFor('schedule_rules_card'),
                      padding: const EdgeInsets.all(18),
                      borderRadius: 26,
                      elevation: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Rules',
                            style: SDESFonts.display(size: 17, weight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Manage your blocked apps and daily focus sessions',
                            style: SDESFonts.body(size: 12.5, color: SDESColors.textMuted),
                          ),
                          const SizedBox(height: 14),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AppRestrictionsScreen()),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6F5FB),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: SDESColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.lock_rounded, size: 18, color: SDESColors.ink),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Blocked Apps ($blockedCount)',
                                      style: SDESFonts.body(
                                        size: 14,
                                        weight: FontWeight.w700,
                                        color: SDESColors.ink,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded,
                                      size: 20, color: SDESColors.textMuted),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: SDESButton(
                              label: 'New Scheduled Session',
                              icon: Icons.add_circle_outline_rounded,
                              gradient: const [Color(0xFF5B21B6), Color(0xFF0D9488)],
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SDESButton(
                              label: 'Plan Schedule with Free AI',
                              icon: Icons.auto_awesome_rounded,
                              isOutlined: true,
                              isSmall: true,
                              onTap: () => AiScheduleBridgeSheet.open(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Active Scheduled Blocks
                if (blocks.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Text(
                      'Your Sessions (${blocks.length})',
                      style: SDESFonts.display(size: 17, weight: FontWeight.w800),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      children: blocks.map((b) {
                        final active = _isSessionActive(b);
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(15),
                          borderRadius: 20,
                          borderColor: active
                              ? SDESColors.emerald.withOpacity(0.5)
                              : SDESColors.cardBorder,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ScheduleDetailScreen(block: b)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: (active ? SDESColors.emerald : SDESColors.violet)
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  active ? Icons.shield_rounded : Icons.schedule_rounded,
                                  color: active ? SDESColors.emerald : SDESColors.violet,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.title,
                                      style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                                    ),
                                    Text(
                                      '${b.startTime} – ${b.endTime} • ${b.category}',
                                      style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (active)
                                const SDESBadge(text: 'LIVE', color: SDESColors.emerald, pulsing: true)
                              else
                                const Icon(Icons.chevron_right_rounded, color: SDESColors.textMuted),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Quick 1-Tap Templates Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: GlassCard(
                    key: tutorial.keyFor('schedule_templates_card'),
                    padding: const EdgeInsets.all(18),
                    borderRadius: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quick Templates',
                          style: SDESFonts.display(size: 17, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        ..._quickIdeas.map((idea) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF9FD),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: SDESColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: idea.color.withOpacity(0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(idea.icon, color: idea.color, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        idea.title,
                                        style: SDESFonts.display(size: 14.5, weight: FontWeight.w800),
                                      ),
                                      Text(
                                        '${idea.start} – ${idea.end}',
                                        style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_rounded, color: SDESColors.violet),
                                  onPressed: () {
                                    schedule.addBlock(
                                      ScheduleBlock(
                                        id: 'tpl_${DateTime.now().millisecondsSinceEpoch}',
                                        title: idea.title,
                                        category: idea.category,
                                        startTime: idea.start,
                                        endTime: idea.end,
                                        color: 'violet',
                                        blockedApps: settings.activeBlockedPackages,
                                      ),
                                    );
                                    tutorial.notifyAction('added_quick_template');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Added "${idea.title}" to Today!')),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
