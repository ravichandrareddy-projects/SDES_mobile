import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import 'ai_schedule_bridge_sheet.dart';

class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key});

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  String _category = 'Coding';
  int _durationMinutes = 60;
  String _deviceMode = 'laptop_strict';
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    final title = _ctrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a task title first')),
      );
      return;
    }

    final now = DateTime.now();
    final end = now.add(Duration(minutes: _durationMinutes));
    final fmt = DateFormat('h:mm a');
    final settings = context.read<SettingsProvider>();

    await context.read<ScheduleProvider>().addBlock(ScheduleBlock(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      category: _category,
      startTime: fmt.format(now),
      endTime: fmt.format(end),
      color: _category == 'Break' ? 'amber' : 'cyan',
      blockType: _category == 'Break' ? 'break' : 'focus',
      source: 'local',
      deviceMode: _deviceMode,
      blockedApps: _category == 'Break' ? const [] : settings.activeBlockedPackages,
    ));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added "$title" (${_durationMinutes}m) to today\'s schedule!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Text('Quick Add', style: SDESFonts.display(size: 20, weight: FontWeight.w800)),
                    const Spacer(),
                    GlassChip(
                      label: 'Use AI (5 LLMs)',
                      icon: Icons.auto_awesome_rounded,
                      selected: true,
                      accent: SDESColors.cyanLight,
                      onTap: () => AiScheduleBridgeSheet.open(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _ctrl,
                            maxLines: 3,
                            style: SDESFonts.display(size: 22, weight: FontWeight.w700),
                            decoration: InputDecoration(
                              hintText: 'What will you execute next?',
                              hintStyle: SDESFonts.display(
                                size: 22,
                                color: SDESColors.textMuted.withOpacity(0.5),
                              ),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                          ),
                          const Divider(height: 24),
                          Text('DURATION', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [25, 45, 60, 90, 120]
                                .map((m) => GlassChip(
                                      label: '${m}m',
                                      selected: _durationMinutes == m,
                                      accent: SDESColors.cyanLight,
                                      onTap: () => setState(() => _durationMinutes = m),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 18),
                          Text('CATEGORY', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['Coding', 'Deep Work', 'Learning', 'Health', 'Break']
                                .map((c) => GlassChip(
                                      label: c,
                                      selected: _category == c,
                                      accent: SDESColors.violetLight,
                                      onTap: () => setState(() => _category = c),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 18),
                          Text('DEVICE LOCK', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              GlassChip(
                                label: 'Laptop Strict (Lock Phone)',
                                selected: _deviceMode == 'laptop_strict',
                                accent: SDESColors.crimson,
                                onTap: () => setState(() => _deviceMode = 'laptop_strict'),
                              ),
                              GlassChip(
                                label: 'Both Devices',
                                selected: _deviceMode == 'both',
                                accent: SDESColors.emerald,
                                onTap: () => setState(() => _deviceMode = 'both'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: SDESButton(
                  label: 'ADD TO SCHEDULE',
                  icon: Icons.check_rounded,
                  onTap: _saveTask,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
