import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    const dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              padding: EdgeInsets.only(
                top: 22,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: const Color(0xEC0E162B),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: SDESColors.glassRim),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        existing == null ? 'Set New Alarm' : 'Edit Alarm',
                        style: SDESFonts.display(size: 20, weight: FontWeight.w800),
                      ),
                      const Spacer(),
                      GlassIconButton(
                        icon: Icons.close_rounded,
                        size: 36,
                        onTap: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    borderRadius: 18,
                    borderColor: SDESColors.amber.withOpacity(0.45),
                    onTap: () async {
                      final picked = await showTimePicker(context: sheetCtx, initialTime: selectedTime);
                      if (picked != null) setSheetState(() => selectedTime = picked);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.alarm_rounded, size: 28, color: SDESColors.amber),
                        const SizedBox(width: 12),
                        Text(
                          selectedTime.format(sheetCtx),
                          style: SDESFonts.mono(
                              size: 30, weight: FontWeight.w800, color: SDESColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: labelController,
                    style: SDESFonts.body(size: 14),
                    decoration: const InputDecoration(
                      labelText: 'Alarm Label',
                      hintText: 'e.g. Morning Deep Work',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('REPEAT DAYS', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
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
                            color: sel ? SDESColors.amber.withOpacity(0.24) : Colors.white.withOpacity(0.05),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? SDESColors.amber : Colors.white.withOpacity(0.14),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              dayNames[i],
                              style: SDESFonts.body(
                                size: 12,
                                weight: sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel ? SDESColors.amber : SDESColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    padding: const EdgeInsets.all(13),
                    borderRadius: 16,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.record_voice_over_rounded, color: SDESColors.cyanLight, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Loud Voice Alert',
                                      style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
                                  Text('Speaks: "Hey ${userProfile.name}, wake up!"',
                                      style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                                ],
                              ),
                            ),
                            SDESToggle(
                              value: useVoice,
                              onChanged: (v) => setSheetState(() => useVoice = v),
                              activeColor: SDESColors.cyanLight,
                            ),
                          ],
                        ),
                        if (useVoice) ...[
                          const SizedBox(height: 10),
                          SDESButton(
                            label: 'TEST VOICE ALERT',
                            icon: Icons.volume_up_rounded,
                            isSmall: true,
                            isOutlined: true,
                            onTap: () {
                              context
                                  .read<AlarmProvider>()
                                  .speakAlarm(userProfile.name, labelController.text.trim());
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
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
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AlarmProvider>(
      builder: (context, alarmProv, _) {
        final alarms = alarmProv.alarms;
        return Scaffold(
          backgroundColor: SDESColors.bg,
          floatingActionButton: SDESButton(
            label: 'Add Alarm',
            icon: Icons.add_alarm_rounded,
            isSmall: true,
            gradient: const [SDESColors.amber, SDESColors.rose],
            onTap: () => _showAddAlarmSheet(context),
          ),
          body: CosmicBackground(
            primaryGlowColor: SDESColors.amber,
            child: SafeArea(
              child: Column(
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
                        Text('Alarms & Voice Alerts',
                            style: SDESFonts.display(size: 20, weight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: alarms.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: GlassCard(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.alarm_off_rounded,
                                        size: 52, color: SDESColors.amber.withOpacity(0.55)),
                                    const SizedBox(height: 12),
                                    Text('No alarms scheduled',
                                        style: SDESFonts.display(size: 18, weight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Tap "Add Alarm" to schedule a spoken wake-up alarm.',
                                      style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 90),
                            itemCount: alarms.length,
                            itemBuilder: (ctx, i) {
                              final alarm = alarms[i];
                              return Dismissible(
                                key: Key(alarm.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: SDESColors.crimson.withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                                ),
                                onDismissed: (_) => alarmProv.deleteAlarm(alarm.id),
                                child: GlassCard(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  borderRadius: 20,
                                  borderColor: alarm.isEnabled
                                      ? SDESColors.amber.withOpacity(0.5)
                                      : SDESColors.glassRim,
                                  onTap: () => _showAddAlarmSheet(context, alarm),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 4,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: alarm.isEnabled ? SDESColors.amber : SDESColors.textMuted,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              alarm.timeString,
                                              style: SDESFonts.mono(
                                                size: 26,
                                                weight: FontWeight.w800,
                                                color: alarm.isEnabled
                                                    ? SDESColors.textPrimary
                                                    : SDESColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    alarm.label,
                                                    style: SDESFonts.body(
                                                      size: 13,
                                                      color: SDESColors.textSecondary,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (alarm.useVoice) ...[
                                                  const SizedBox(width: 8),
                                                  const SDESBadge(
                                                    text: 'VOICE TTS',
                                                    color: SDESColors.cyanLight,
                                                    fontSize: 7.5,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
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
