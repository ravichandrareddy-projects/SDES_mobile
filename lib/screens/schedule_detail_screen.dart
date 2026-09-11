import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';
import 'focus_screen.dart';
import 'app_picker_screen.dart';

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
  List<String> _blockedPackages = []; // package names selected to block

  final List<String> _categories = ['Deep Work', 'Learning', 'Health', 'Planning', 'Break'];
  final List<Map<String, dynamic>> _colors = [
    {'name': 'violet', 'color': SDESColors.violet},
    {'name': 'cyan', 'color': SDESColors.cyan},
    {'name': 'emerald', 'color': SDESColors.emerald},
    {'name': 'amber', 'color': SDESColors.amber},
    {'name': 'rose', 'color': SDESColors.rose},
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.block?.title ?? '');
    _tasksController = TextEditingController(text: widget.block?.tasks.join(', ') ?? '');

    // Default to current time rounded to nearest 30 min
    final now = TimeOfDay.now();
    _startTime = TimeOfDay(hour: now.hour, minute: now.minute < 30 ? 0 : 30);
    _endTime = TimeOfDay(
      hour: (_startTime.hour + 1) % 24,
      minute: _startTime.minute,
    );

    _category = widget.block?.category ?? 'Deep Work';
    _color = widget.block?.color ?? 'violet';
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
      MaterialPageRoute(
        builder: (_) => AppPickerScreen(initialSelected: _blockedPackages),
      ),
    );
    if (result != null) {
      setState(() => _blockedPackages = result);
    }
  }

  /// Duration of this block in minutes
  int get _durationMinutes {
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;
    final diff = endMins - startMins;
    return diff > 0 ? diff : diff + 24 * 60;
  }

  void _saveSchedule() {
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
      tasks: rawTasks.isEmpty ? [title] : rawTasks,
      blockedApps: _blockedPackages,
      blockType: _category.toLowerCase() == 'break' ? 'break' : 'focus',
    );

    if (widget.block == null) {
      provider.addBlock(newBlock);
    } else {
      provider.updateBlock(newBlock);
    }

    Navigator.pop(context);
  }

  void _startFocusNow() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title first')),
      );
      return;
    }
    // Save first, then start focus (merge global blocks too)
    _saveSchedule();
    final focus = context.read<FocusProvider>();
    final settings = context.read<SettingsProvider>();
    focus.setTask(
      title,
      '${_formatTime(_startTime)} — ${_formatTime(_endTime)}',
      Duration(minutes: _durationMinutes),
    );
    focus.setBlockedApps(_blockedPackages);
    final global = settings.blockedApps
        .where((a) => a.isBlocked || a.blockDuringFocus)
        .map((a) => a.packageName)
        .toList();
    focus.startFocusWith(extraApps: global);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const FocusScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _getSelectedColor();
    final isNew = widget.block == null;

    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: currentColor,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SDESStatusBar(),
              // ── Header ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: SDESColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SDESColors.borderSlate),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: SDESColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isNew ? 'Create Schedule' : 'Edit Schedule',
                      style: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: SDESColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Form ──────────────────────────────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Title
                    _label('SESSION TITLE'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      style: const TextStyle(fontFamily: 'Inter', color: SDESColors.textPrimary),
                      decoration: _inputDecor('e.g. Study Flutter, Read Chapter 3', currentColor),
                    ),
                    const SizedBox(height: 20),

                    // Time Row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('START TIME'),
                              const SizedBox(height: 8),
                              _timePicker(_formatTime(_startTime), currentColor, _pickStartTime, Icons.access_time_rounded),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('END TIME'),
                              const SizedBox(height: 8),
                              _timePicker(_formatTime(_endTime), currentColor, _pickEndTime, Icons.access_time_filled_rounded),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Duration: ${_durationMinutes} min',
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 10,
                        color: currentColor,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Category
                    _label('CATEGORY'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((cat) {
                        final isSelected = _category == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _category = cat),
                          selectedColor: currentColor.withOpacity(0.25),
                          backgroundColor: SDESColors.surface,
                          labelStyle: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? currentColor : SDESColors.textSecondary,
                          ),
                          side: BorderSide(color: isSelected ? currentColor : SDESColors.borderSlate),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Color
                    _label('COLOR THEME'),
                    const SizedBox(height: 8),
                    Row(
                      children: _colors.map((c) {
                        final cName = c['name'] as String;
                        final cColor = c['color'] as Color;
                        final isSelected = _color == cName;
                        return GestureDetector(
                          onTap: () => setState(() => _color = cName),
                          child: Container(
                            margin: const EdgeInsets.only(right: 12),
                            width: 38, height: 38,
                            decoration: BoxDecoration(
                              color: cColor.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? cColor : SDESColors.borderSlate,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                            child: isSelected
                                ? Icon(Icons.check_rounded, color: cColor, size: 20)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // ── Block Apps Section ────────────────────────────────
                    _label('BLOCK APPS DURING SESSION'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickApps,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SDESColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _blockedPackages.isEmpty
                                ? SDESColors.borderSlate
                                : SDESColors.crimson.withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: SDESColors.crimson.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.shield_rounded,
                                  color: SDESColors.crimson, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _blockedPackages.isEmpty
                                        ? 'Tap to select apps to block'
                                        : '${_blockedPackages.length} app${_blockedPackages.length == 1 ? '' : 's'} will be blocked',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _blockedPackages.isEmpty
                                          ? SDESColors.textMuted
                                          : SDESColors.crimson,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _blockedPackages.isEmpty
                                        ? 'Scans your installed apps'
                                        : 'Tap to change selection',
                                    style: const TextStyle(
                                      fontFamily: 'JetBrainsMono',
                                      fontSize: 9,
                                      color: SDESColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: SDESColors.textMuted, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Subtasks
                    _label('SUBTASKS (COMMA SEPARATED)'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _tasksController,
                      style: const TextStyle(fontFamily: 'Inter', color: SDESColors.textPrimary),
                      decoration: _inputDecor(
                          'e.g. Read Chapter 1, Solve 5 Problems', currentColor),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 32),

                    // Save Button
                    SDESButton(
                      label: isNew ? 'CREATE SCHEDULE' : 'SAVE CHANGES',
                      icon: isNew ? Icons.add_circle_outline_rounded : Icons.save_rounded,
                      gradient: [currentColor, currentColor.withOpacity(0.7)],
                      onTap: _saveSchedule,
                    ),
                    const SizedBox(height: 12),

                    // Start Focus Now
                    SDESButton(
                      label: 'START FOCUS NOW',
                      icon: Icons.play_arrow_rounded,
                      isOutlined: true,
                      onTap: _startFocusNow,
                    ),

                    if (!isNew) ...[
                      const SizedBox(height: 12),
                      SDESButton(
                        label: 'DELETE BLOCK',
                        isOutlined: true,
                        onTap: () {
                          if (widget.block != null) {
                            context.read<ScheduleProvider>().deleteBlock(widget.block!.id);
                          }
                          Navigator.pop(context);
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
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
        style: const TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 10,
          color: SDESColors.textMuted,
          letterSpacing: 1,
        ),
      );

  InputDecoration _inputDecor(String hint, Color focusColor) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: SDESColors.textMuted),
        filled: true,
        fillColor: SDESColors.surface,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: SDESColors.borderSlate)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: SDESColors.borderSlate)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: focusColor)),
      );

  Widget _timePicker(String label, Color color, VoidCallback onTap, IconData icon) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: SDESColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SDESColors.borderSlate),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: SDESColors.textPrimary)),
            ],
          ),
        ),
      );
}
