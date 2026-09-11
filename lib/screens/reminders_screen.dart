import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/reminder_provider.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'critical': return SDESColors.crimson;
      case 'high': return SDESColors.amber;
      case 'medium': return SDESColors.violet;
      case 'low': return SDESColors.emerald;
      default: return SDESColors.cyan;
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
      backgroundColor: SDESColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 24,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Create Reminder', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close_rounded, color: SDESColors.textMuted), onPressed: () => Navigator.pop(sheetCtx)),
                ],
              ),
              const SizedBox(height: 16),

              // Time Picker Button
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(context: sheetCtx, initialTime: selectedTime);
                  if (picked != null) {
                    setModalState(() => selectedTime = picked);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: SDESColors.cyan.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SDESColors.cyan.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.notifications_active_rounded, size: 28, color: SDESColors.cyan),
                      const SizedBox(width: 12),
                      Text(
                        selectedTime.format(sheetCtx),
                        style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 28, fontWeight: FontWeight.w800, color: SDESColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Input
              const Text('REMINDER TITLE', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
              const SizedBox(height: 8),
              TextField(
                controller: titleCtrl,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: SDESColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Call Mom, Eat Dinner, Study CS50',
                  hintStyle: const TextStyle(color: SDESColors.textMuted),
                  filled: true, fillColor: SDESColors.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.cyan)),
                ),
              ),
              const SizedBox(height: 16),

              // Spoken Message Input
              const Text('NOTIFICATION MESSAGE', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
              const SizedBox(height: 8),
              TextField(
                controller: msgCtrl,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: SDESColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Hey! It is time to call Mom!',
                  hintStyle: const TextStyle(color: SDESColors.textMuted),
                  filled: true, fillColor: SDESColors.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.cyan)),
                ),
              ),
              const SizedBox(height: 16),

              // Urgency Selector
              const Text('URGENCY LEVEL', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
              const SizedBox(height: 8),
              Row(
                children: ['low', 'medium', 'high', 'critical'].map((u) {
                  final sel = urgency == u;
                  final uColor = _urgencyColor(u);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setModalState(() => urgency = u),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: sel ? uColor.withOpacity(0.25) : SDESColors.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: sel ? uColor : SDESColors.borderSlate),
                        ),
                        child: Center(
                          child: Text(
                            u.toUpperCase(),
                            style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? uColor : SDESColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Save Button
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReminderProvider>(
      builder: (context, reminders, _) {
        return Scaffold(
          backgroundColor: SDESColors.bg,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddReminder(context, reminders),
            backgroundColor: SDESColors.cyan,
            icon: const Icon(Icons.add_alert_rounded, color: Colors.black),
            label: const Text('Add Reminder', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, color: Colors.black)),
          ),
          body: CosmicBackground(
            primaryGlowColor: SDESColors.cyan,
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
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: SDESColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: SDESColors.borderSlate)),
                            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: SDESColors.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Reminders', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                        const Spacer(),
                        SDESBadge(text: '${reminders.activeCount} ACTIVE', color: SDESColors.cyan, fontSize: 8),
                      ],
                    ),
                  ),

                  // Quick presets row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text('QUICK ADD: ', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                          ...['Call Mom 📞', 'Eat Dinner 🍽️', 'Take Break ☕', 'Go to Gym 🏋️'].map((preset) {
                            return GestureDetector(
                              onTap: () => _showAddReminder(context, reminders, preset.split(' ')[0] + ' ' + preset.split(' ')[1]),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: SDESColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: SDESColors.borderSlate),
                                ),
                                child: Text(preset, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.cyan)),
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
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.notifications_none_rounded, size: 64, color: SDESColors.textMuted.withOpacity(0.4)),
                                const SizedBox(height: 16),
                                const Text('No reminders set', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 18, color: SDESColors.textMuted)),
                                const SizedBox(height: 8),
                                const Text('Tap "Add Reminder" or select a Quick Add preset above', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted), textAlign: TextAlign.center),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                                  decoration: BoxDecoration(color: SDESColors.crimson, borderRadius: BorderRadius.circular(14)),
                                  alignment: Alignment.centerRight,
                                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                                ),
                                onDismissed: (_) => reminders.deleteReminder(r.id),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: r.isEnabled ? SDESColors.surface : SDESColors.surface.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: SDESColors.borderSlate),
                                      ),
                                      child: IntrinsicHeight(
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              color: r.isEnabled ? color : SDESColors.borderSlate,
                                            ),
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.all(14),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(r.timeString, style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 24, fontWeight: FontWeight.w800, color: r.isEnabled ? SDESColors.textPrimary : SDESColors.textMuted)),
                                                          const SizedBox(height: 4),
                                                          Row(
                                                            children: [
                                                              Expanded(child: Text(r.title, style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: r.isEnabled ? SDESColors.textSecondary : SDESColors.textMuted), overflow: TextOverflow.ellipsis)),
                                                              const SizedBox(width: 8),
                                                              SDESBadge(text: r.urgency.toUpperCase(), color: color, fontSize: 7),
                                                            ],
                                                          ),
                                                          if (r.message.isNotEmpty && r.message != r.title)
                                                            Padding(
                                                              padding: const EdgeInsets.only(top: 4),
                                                              child: Text(r.message, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textMuted), overflow: TextOverflow.ellipsis),
                                                            ),
                                                        ],
                                                      ),
                                                    ),
                                                    SDESToggle(value: r.isEnabled, onChanged: (_) => reminders.toggleReminder(r.id), activeColor: color),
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
