import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'focus_screen.dart';
import 'app_picker_screen.dart';
import 'permissions_setup_screen.dart';

class ScheduleDetailScreen extends StatefulWidget {
  final ScheduleBlock? block;
  const ScheduleDetailScreen({super.key, this.block});

  @override
  State<ScheduleDetailScreen> createState() => _ScheduleDetailScreenState();
}

class _ScheduleDetailScreenState extends State<ScheduleDetailScreen> {
  late TextEditingController _titleController;
  late TextEditingController _tasksController;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late String _category;
  late String _color;
  late String _deviceMode;
  List<String> _blockedPackages = [];

  final List<String> _categories = const ['Deep Work', 'Coding', 'Learning', 'Health', 'Break'];
  final List<Map<String, dynamic>> _colors = const [
    {'name': 'violet', 'color': SDESColors.violetLight},
    {'name': 'cyan', 'color': SDESColors.cyanLight},
    {'name': 'emerald', 'color': SDESColors.emerald},
    {'name': 'amber', 'color': SDESColors.amber},
    {'name': 'rose', 'color': SDESColors.rose},
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.block?.title ?? '');
    _tasksController = TextEditingController(text: widget.block?.tasks.join(', ') ?? '');

    final now = TimeOfDay.now();
    _startTime = TimeOfDay(hour: now.hour, minute: now.minute < 30 ? 0 : 30);
    _endTime = TimeOfDay(hour: (_startTime.hour + 1) % 24, minute: _startTime.minute);

    _category = widget.block?.category ?? 'Deep Work';
    _color = widget.block?.color ?? 'violet';
    _deviceMode = widget.block?.deviceMode ?? 'both';
    _blockedPackages = List.from(widget.block?.blockedApps ?? []);

    if (widget.block != null) {
      try {
        final fmt = DateFormat('h:mm a');
        final s = fmt.parse(widget.block!.startTime);
        final e = fmt.parse(widget.block!.endTime);
        _startTime = TimeOfDay(hour: s.hour, minute: s.minute);
        _endTime = TimeOfDay(hour: e.hour, minute: e.minute);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _tasksController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('h:mm a').format(dt);
  }

  Color _getSelectedColor() {
    final found = _colors.firstWhere((c) => c['name'] == _color, orElse: () => _colors[0]);
    return found['color'] as Color;
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _startTime);
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(context: context, initialTime: _endTime);
    if (picked != null) setState(() => _endTime = picked);
  }

  Future<void> _pickApps() async {
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(builder: (_) => AppPickerScreen(initialSelected: _blockedPackages)),
    );
    if (result != null) setState(() => _blockedPackages = result);
  }

  int get _durationMinutes {
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;
    final diff = endMins - startMins;
    return diff > 0 ? diff : diff + 24 * 60;
  }

  void _saveSchedule({bool pop = true}) {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a schedule title')),
      );
      return;
    }

    final rawTasks = _tasksController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final provider = context.read<ScheduleProvider>();
    final newBlock = ScheduleBlock(
      id: widget.block?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: _formatTime(_startTime),
      endTime: _formatTime(_endTime),
      title: title,
      category: _category,
      color: _color,
      source: widget.block?.source ?? 'local',
      deviceMode: _deviceMode,
      tasks: rawTasks.isEmpty ? [title] : rawTasks,
      blockedApps: _blockedPackages,
      allowedApps: widget.block?.allowedApps ?? const [],
      mobileAllowedApps: _deviceMode == 'laptop_strict'
          ? const []
          : (widget.block?.mobileAllowedApps ?? const []),
      allowedWebsites: widget.block?.allowedWebsites ?? const [],
      allowedFiles: widget.block?.allowedFiles ?? const [],
      blockType: _category.toLowerCase() == 'break' ? 'break' : 'focus',
    );

    if (widget.block == null) {
      provider.addBlock(newBlock);
    } else {
      provider.updateBlock(newBlock);
    }

    if (pop) Navigator.pop(context);
  }

  Future<void> _startFocusNow() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title first')),
      );
      return;
    }
    final perms = context.read<SystemPermissionsProvider>();
    await perms.refresh();
    if (!mounted) return;
    if (!perms.blockingReady) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
      );
      if (!mounted) return;
      await perms.refresh();
      if (!perms.blockingReady) return;
    }
    _saveSchedule(pop: false);
    final focus = context.read<FocusProvider>();
    final settings = context.read<SettingsProvider>();
    final explicitMobileAllow = widget.block?.mobileAllowedApps ?? const <String>[];
    final allowed = _deviceMode == 'laptop_strict'
        ? const <String>[]
        : (explicitMobileAllow.isNotEmpty
            ? explicitMobileAllow
            : settings.allowedDuringFocusPackages);
    focus.setTask(
      title,
      '${_formatTime(_startTime)} — ${_formatTime(_endTime)}',
      Duration(minutes: _durationMinutes),
      deviceMode: _deviceMode,
    );
    focus.setBlockedApps(_blockedPackages);
    focus.startFocusWith(
      extraApps: settings.activeBlockedPackages,
      blockAll: settings.blockAllDuringFocus || _deviceMode == 'laptop_strict',
      allowedApps: allowed,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const FocusScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _getSelectedColor();
    final isNew = widget.block == null;
    final existing = widget.block;

    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: currentColor,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isNew ? 'Create Schedule' : 'Edit Schedule',
                      style: SDESFonts.display(size: 20, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('SESSION TITLE'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _titleController,
                            style: SDESFonts.body(size: 14, weight: FontWeight.w600),
                            decoration: const InputDecoration(
                              hintText: 'e.g. Python Core & DSA Practice',
                            ),
                          ),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('START'),
                                    const SizedBox(height: 8),
                                    _timeButton(_formatTime(_startTime), currentColor, _pickStartTime),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('END'),
                                    const SizedBox(height: 8),
                                    _timeButton(_formatTime(_endTime), currentColor, _pickEndTime),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Duration: $_durationMinutes min',
                            style: SDESFonts.mono(size: 10, color: currentColor, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 18),

                          _label('DEVICE MODE'),
                          const SizedBox(height: 8),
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
                                label: 'Mobile OK',
                                selected: _deviceMode == 'mobile_allowed',
                                accent: SDESColors.emerald,
                                onTap: () => setState(() => _deviceMode = 'mobile_allowed'),
                              ),
                              GlassChip(
                                label: 'Both',
                                selected: _deviceMode == 'both',
                                accent: SDESColors.cyanLight,
                                onTap: () => setState(() => _deviceMode = 'both'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          _label('CATEGORY'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories
                                .map((cat) => GlassChip(
                                      label: cat,
                                      selected: _category == cat,
                                      accent: currentColor,
                                      onTap: () => setState(() => _category = cat),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 18),

                          _label('ACCENT COLOR'),
                          const SizedBox(height: 8),
                          Row(
                            children: _colors.map((c) {
                              final cName = c['name'] as String;
                              final cColor = c['color'] as Color;
                              final sel = _color == cName;
                              return GestureDetector(
                                onTap: () => setState(() => _color = cName),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 12),
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: cColor.withOpacity(0.22),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: sel ? cColor : Colors.white.withOpacity(0.16),
                                      width: sel ? 2.5 : 1,
                                    ),
                                  ),
                                  child: sel ? Icon(Icons.check_rounded, color: cColor, size: 18) : null,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Show whitelisted resources if synced from AI / Desktop
                    if (existing != null &&
                        (existing.allowedApps.isNotEmpty || existing.allowedWebsites.isNotEmpty)) ...[
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        borderColor: SDESColors.cyan.withOpacity(0.35),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('WHITELISTED DESKTOP APPS & WEBSITES'),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ...existing.allowedApps.map(
                                  (a) => SDESBadge(text: a, color: SDESColors.violetLight, fontSize: 8.5),
                                ),
                                ...existing.allowedWebsites.map(
                                  (u) => SDESBadge(text: u, color: SDESColors.cyanLight, fontSize: 8.5),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    GlassCard(
                      padding: const EdgeInsets.all(15),
                      borderColor: _blockedPackages.isEmpty
                          ? SDESColors.glassRim
                          : SDESColors.crimson.withOpacity(0.45),
                      onTap: _pickApps,
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: SDESColors.crimson.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(Icons.shield_rounded, color: SDESColors.crimson, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _blockedPackages.isEmpty
                                      ? 'Pick Android apps to block'
                                      : '${_blockedPackages.length} app${_blockedPackages.length == 1 ? '' : 's'} blocked',
                                  style: SDESFonts.body(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: _blockedPackages.isEmpty
                                        ? SDESColors.textPrimary
                                        : SDESColors.crimson,
                                  ),
                                ),
                                Text(
                                  'Global App Shield list is also enforced automatically',
                                  style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: SDESColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('SUBTASKS (COMMA SEPARATED)'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _tasksController,
                            style: SDESFonts.body(size: 13),
                            decoration: const InputDecoration(
                              hintText: 'e.g. Read Chapter 1, Solve 5 Problems',
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    SDESButton(
                      label: isNew ? 'CREATE SCHEDULE' : 'SAVE CHANGES',
                      icon: isNew ? Icons.add_circle_outline_rounded : Icons.save_rounded,
                      gradient: [currentColor, SDESColors.cyan],
                      onTap: _saveSchedule,
                    ),
                    const SizedBox(height: 10),
                    SDESButton(
                      label: 'START FOCUS NOW',
                      icon: Icons.play_arrow_rounded,
                      isOutlined: true,
                      onTap: _startFocusNow,
                    ),
                    if (!isNew) ...[
                      const SizedBox(height: 10),
                      SDESButton(
                        label: 'DELETE BLOCK',
                        icon: Icons.delete_outline_rounded,
                        isOutlined: true,
                        gradient: const [SDESColors.crimson, SDESColors.rose],
                        onTap: () {
                          context.read<ScheduleProvider>().deleteBlock(widget.block!.id);
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: SDESFonts.mono(size: 10, color: SDESColors.textMuted, letterSpacing: 1.2),
      );

  Widget _timeButton(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SDESColors.cardBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.access_time_rounded, size: 17, color: color),
            const SizedBox(width: 8),
            Text(label, style: SDESFonts.mono(size: 13, weight: FontWeight.w700, color: SDESColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
