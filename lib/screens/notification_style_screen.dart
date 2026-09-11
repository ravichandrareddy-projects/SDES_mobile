import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';

class NotificationStyleScreen extends StatelessWidget {
  const NotificationStyleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return Scaffold(backgroundColor: SDESColors.bg, body: CosmicBackground(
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
                      const Text('Notification Style', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    children: [
                      const Text('STYLE TEMPLATES', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                      const SizedBox(height: 12),
                      _StyleCard(
                        title: 'Minimal',
                        description: 'Only current task and timer.',
                        isSelected: settings.notificationStyle == 'minimal',
                        onTap: () => settings.setNotificationStyle('minimal'),
                      ),
                      const SizedBox(height: 10),
                      _StyleCard(
                        title: 'Detailed',
                        description: 'Shows next tasks and discipline score.',
                        isSelected: settings.notificationStyle == 'detailed',
                        onTap: () => settings.setNotificationStyle('detailed'),
                      ),
                      const SizedBox(height: 10),
                      _StyleCard(
                        title: 'Silent',
                        description: 'No visual notifications, vibration only.',
                        isSelected: settings.notificationStyle == 'silent',
                        onTap: () => settings.setNotificationStyle('silent'),
                      ),
                      const SizedBox(height: 24),
                      const Text('MODIFIERS', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                      const SizedBox(height: 12),
                      GlassCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Expanded(child: Text('Lockscreen Countdown', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary))),
                                SDESToggle(value: settings.lockscreenCountdown, onChanged: (_) => settings.toggleLockscreenCountdown()),
                              ],
                            ),
                            const Divider(),
                            Row(
                              children: [
                                const Expanded(child: Text('Mask Sensitive Names', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary))),
                                SDESToggle(value: settings.maskSensitive, onChanged: (_) => settings.toggleMaskSensitive()),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ));
      },
    );
  }
}

class _StyleCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _StyleCard({required this.title, required this.description, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? SDESColors.cyan.withOpacity(0.1) : SDESColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? SDESColors.cyan : SDESColors.borderSlate, width: isSelected ? 1.5 : 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isSelected ? Icons.check_circle_rounded : Icons.circle_outlined, size: 18, color: isSelected ? SDESColors.cyan : SDESColors.textMuted),
                const SizedBox(width: 8),
                Text(title, style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: isSelected ? SDESColors.cyan : SDESColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Text(description, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: SDESColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }
}
