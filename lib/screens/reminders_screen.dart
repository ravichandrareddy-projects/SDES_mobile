import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/reminder_provider.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'critical':
        return SDESColors.crimson;
      case 'high':
        return SDESColors.amber;
      case 'medium':
        return SDESColors.violetLight;
      case 'low':
        return SDESColors.emerald;
      default:
        return SDESColors.cyanLight;
    }
  }

  void _showAddReminder(BuildContext context, ReminderProvider reminders, [String? presetTitle]) {
    final titleCtrl = TextEditingController(text: presetTitle ?? '');
    final msgCtrl = TextEditingController(text: presetTitle != null ? 'Time to $presetTitle!' : '');
    TimeOfDay selectedTime = TimeOfDay.now();
    String urgency = 'medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setModalState) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 22,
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
                      Text('Create Reminder',
                          style: SDESFonts.display(size: 20, weight: FontWeight.w800)),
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
                    borderColor: SDESColors.cyanLight.withOpacity(0.45),
                    onTap: () async {
                      final picked = await showTimePicker(context: sheetCtx, initialTime: selectedTime);
                      if (picked != null) setModalState(() => selectedTime = picked);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.notifications_active_rounded,
                            size: 26, color: SDESColors.cyanLight),
                        const SizedBox(width: 12),
                        Text(
                          selectedTime.format(sheetCtx),
                          style: SDESFonts.mono(
                              size: 28, weight: FontWeight.w800, color: SDESColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    style: SDESFonts.body(size: 14),
                    decoration: const InputDecoration(
                      labelText: 'Reminder Title',
                      hintText: 'e.g. Call Mom, Review Python Notes',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: msgCtrl,
                    style: SDESFonts.body(size: 14),
                    decoration: const InputDecoration(
                      labelText: 'Notification Message',
                      hintText: 'e.g. Time to stay sharp!',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('URGENCY LEVEL', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['low', 'medium', 'high', 'critical'].map((u) {
                      return GlassChip(
                        label: u.toUpperCase(),
                        selected: urgency == u,
                        accent: _urgencyColor(u),
                        onTap: () => setModalState(() => urgency = u),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SDESButton(
                    label: 'SAVE REMINDER',
                    icon: Icons.notifications_active_rounded,
                    gradient: const [SDESColors.cyan, SDESColors.violet],
                    onTap: () {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      reminders.addReminder(ReminderModel(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: title,
                        message: msgCtrl.text.trim().isEmpty ? title : msgCtrl.text.trim(),
                        hour: selectedTime.hour,
                        minute: selectedTime.minute,
                        urgency: urgency,
                        isEnabled: true,
                      ));
                      Navigator.pop(sheetCtx);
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
    return Consumer<ReminderProvider>(
      builder: (context, reminders, _) {
        return Scaffold(
          backgroundColor: SDESColors.bg,
          floatingActionButton: SDESButton(
            label: 'Add Reminder',
            icon: Icons.add_alert_rounded,
            isSmall: true,
            gradient: const [SDESColors.cyan, SDESColors.violet],
            onTap: () => _showAddReminder(context, reminders),
          ),
          body: CosmicBackground(
            primaryGlowColor: SDESColors.cyan,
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
                        Text('Reminders', style: SDESFonts.display(size: 21, weight: FontWeight.w800)),
                        const Spacer(),
                        SDESBadge(text: '${reminders.activeCount} ACTIVE', color: SDESColors.cyanLight),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Text('QUICK: ', style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                          ...['Call Mom', 'Hydrate', 'Take Break', 'Review Notes'].map((preset) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GlassChip(
                                label: preset,
                                accent: SDESColors.cyanLight,
                                onTap: () => _showAddReminder(context, reminders, preset),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: reminders.reminders.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: GlassCard(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.notifications_none_rounded,
                                        size: 52, color: SDESColors.cyanLight.withOpacity(0.55)),
                                    const SizedBox(height: 12),
                                    Text('No reminders yet',
                                        style: SDESFonts.display(size: 18, weight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Tap "Add Reminder" or pick a quick preset above.',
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
                            itemCount: reminders.reminders.length,
                            itemBuilder: (context, i) {
                              final r = reminders.reminders[i];
                              final color = _urgencyColor(r.urgency);
                              return Dismissible(
                                key: Key(r.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: SDESColors.crimson.withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  alignment: Alignment.centerRight,
                                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                                ),
                                onDismissed: (_) => reminders.deleteReminder(r.id),
                                child: GlassCard(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(15),
                                  borderRadius: 20,
                                  borderColor: r.isEnabled ? color.withOpacity(0.45) : SDESColors.glassRim,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 4,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: r.isEnabled ? color : SDESColors.textMuted,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              r.timeString,
                                              style: SDESFonts.mono(
                                                size: 23,
                                                weight: FontWeight.w800,
                                                color: r.isEnabled
                                                    ? SDESColors.textPrimary
                                                    : SDESColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    r.title,
                                                    style: SDESFonts.body(
                                                      size: 13,
                                                      weight: FontWeight.w600,
                                                      color: r.isEnabled
                                                          ? SDESColors.textSecondary
                                                          : SDESColors.textMuted,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                SDESBadge(text: r.urgency.toUpperCase(), color: color, fontSize: 7.5),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      SDESToggle(
                                        value: r.isEnabled,
                                        onChanged: (_) => reminders.toggleReminder(r.id),
                                        activeColor: color,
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
