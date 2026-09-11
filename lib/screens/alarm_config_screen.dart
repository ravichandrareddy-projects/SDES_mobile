import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/alarm_provider.dart';
import '../providers/user_profile_provider.dart';

class AlarmConfigScreen extends StatelessWidget {
  const AlarmConfigScreen({super.key});

  void _showAddAlarmSheet(BuildContext context, [AlarmModel? existing]) {
    final userProfile = context.read<UserProfileProvider>();
    TimeOfDay selectedTime = existing != null
        ? TimeOfDay(hour: existing.hour, minute: existing.minute)
        : TimeOfDay.now();

    final labelController = TextEditingController(text: existing?.label ?? 'Wake Up & Grind');
    bool useVoice = existing?.useVoice ?? true;
    List<bool> repeatDays = existing != null ? List.from(existing.repeatDays) : List.filled(7, true);
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: SDESColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 24,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        existing == null ? 'Set New Alarm' : 'Edit Alarm',
                        style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: SDESColors.textMuted),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Time Picker Display Button
                  GestureDetector(
                    onTap: () async {
                      final picked = await showTimePicker(context: sheetCtx, initialTime: selectedTime);
                      if (picked != null) {
                        setSheetState(() => selectedTime = picked);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                      decoration: BoxDecoration(
                        color: SDESColors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SDESColors.amber.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.alarm_rounded, size: 28, color: SDESColors.amber),
                          const SizedBox(width: 12),
                          Text(
                            selectedTime.format(sheetCtx),
                            style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 32, fontWeight: FontWeight.w800, color: SDESColors.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Alarm Label
                  const Text('ALARM LABEL', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: labelController,
                    style: const TextStyle(fontFamily: 'Inter', color: SDESColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'e.g. Call Mom, Eat Dinner, Morning Wakeup',
                      hintStyle: const TextStyle(color: SDESColors.textMuted),
                      filled: true,
                      fillColor: SDESColors.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.amber)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Repeat Days Chips
                  const Text('REPEAT DAYS', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (i) {
                      final sel = repeatDays[i];
                      return GestureDetector(
                        onTap: () => setSheetState(() => repeatDays[i] = !repeatDays[i]),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: sel ? SDESColors.amber.withOpacity(0.25) : SDESColors.bg,
                            shape: BoxShape.circle,
                            border: Border.all(color: sel ? SDESColors.amber : SDESColors.borderSlate),
                          ),
                          child: Center(
                            child: Text(
                              dayNames[i][0],
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel ? SDESColors.amber : SDESColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),

                  // TTS Voice Alert Toggle & Preview
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SDESColors.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SDESColors.borderSlate),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.record_voice_over_rounded, color: SDESColors.cyan, size: 20),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Loud Voice Alert', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: SDESColors.textPrimary)),
                                  Text('Speaks: "Hey [Name], wake up!"', style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textMuted)),
                                ],
                              ),
                            ),
                            SDESToggle(
                              value: useVoice,
                              onChanged: (v) => setSheetState(() => useVoice = v),
                              activeColor: SDESColors.cyan,
                            ),
                          ],
                        ),
                        if (useVoice) ...[
                          const SizedBox(height: 8),
                          SDESButton(
                            label: 'TEST VOICE ALERT NOW',
                            icon: Icons.volume_up_rounded,
                            isOutlined: true,
                            onTap: () {
                              final alarmProv = context.read<AlarmProvider>();
                              alarmProv.speakAlarm(userProfile.name, labelController.text.trim());
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save Alarm Button
                  SDESButton(
                    label: existing == null ? 'SET ALARM' : 'SAVE ALARM',
                    icon: Icons.alarm_add_rounded,
                    gradient: const [SDESColors.amber, SDESColors.rose],
                    onTap: () async {
                      final alarmProv = context.read<AlarmProvider>();
                      final newAlarm = AlarmModel(
                        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                        label: labelController.text.trim().isEmpty ? 'Alarm' : labelController.text.trim(),
                        hour: selectedTime.hour,
                        minute: selectedTime.minute,
                        repeatDays: repeatDays,
                        useVoice: useVoice,
                        userName: userProfile.name,
                      );

                      if (existing == null) {
                        await alarmProv.addAlarm(newAlarm);
                      } else {
                        await alarmProv.updateAlarm(newAlarm);
                      }

                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AlarmProvider>(
      builder: (context, alarmProv, _) {
        final alarms = alarmProv.alarms;

        return Scaffold(
          backgroundColor: SDESColors.bg,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddAlarmSheet(context),
            backgroundColor: SDESColors.amber,
            icon: const Icon(Icons.add_alarm_rounded, color: Colors.black),
            label: const Text('Add Alarm', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, color: Colors.black)),
          ),
          body: CosmicBackground(
            primaryGlowColor: SDESColors.amber,
            child: SafeArea(
              child: Column(
                children: [
                  const SDESStatusBar(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(color: SDESColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: SDESColors.borderSlate)),
                            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: SDESColors.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Alarms & Voice Alerts', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: alarms.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.alarm_off_rounded, size: 64, color: SDESColors.textMuted.withOpacity(0.4)),
                                const SizedBox(height: 16),
                                const Text('No alarms scheduled', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 18, color: SDESColors.textMuted)),
                                const SizedBox(height: 8),
                                const Text('Tap "Add Alarm" to set a voice wake-up alarm', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: alarms.length,
                            itemBuilder: (ctx, i) {
                              final alarm = alarms[i];
                              return Dismissible(
                                key: Key(alarm.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  color: SDESColors.rose,
                                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                                ),
                                onDismissed: (_) => alarmProv.deleteAlarm(alarm.id),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: alarm.isEnabled ? SDESColors.surface : SDESColors.surface.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: alarm.isEnabled ? SDESColors.amber.withOpacity(0.6) : SDESColors.borderSlate),
                                      ),
                                      child: IntrinsicHeight(
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              color: alarm.isEnabled ? SDESColors.amber : SDESColors.borderSlate,
                                            ),
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.all(16),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: GestureDetector(
                                                        onTap: () => _showAddAlarmSheet(context, alarm),
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(
                                                              alarm.timeString,
                                                              style: TextStyle(
                                                                fontFamily: 'JetBrainsMono',
                                                                fontSize: 28,
                                                                fontWeight: FontWeight.w800,
                                                                color: alarm.isEnabled ? SDESColors.textPrimary : SDESColors.textMuted,
                                                              ),
                                                            ),
                                                            const SizedBox(height: 4),
                                                            Row(
                                                              children: [
                                                                Text(alarm.label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textSecondary)),
                                                                if (alarm.useVoice) ...[
                                                                  const SizedBox(width: 8),
                                                                  SDESBadge(text: 'VOICE TTS', color: SDESColors.cyan, fontSize: 7),
                                                                ],
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    SDESToggle(
                                                      value: alarm.isEnabled,
                                                      onChanged: (_) => alarmProv.toggleAlarm(alarm.id),
                                                      activeColor: SDESColors.amber,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
