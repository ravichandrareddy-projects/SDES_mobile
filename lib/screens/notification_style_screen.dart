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
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Text('Notification Style',
                            style: SDESFonts.display(size: 20, weight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        Text('STYLE TEMPLATES',
                            style: SDESFonts.mono(size: 10, color: SDESColors.textMuted, letterSpacing: 1.4)),
                        const SizedBox(height: 10),
                        _StyleCard(
                          title: 'Minimal',
                          description: 'Only current task and clean remaining timer.',
                          isSelected: settings.notificationStyle == 'minimal',
                          onTap: () => settings.setNotificationStyle('minimal'),
                        ),
                        const SizedBox(height: 10),
                        _StyleCard(
                          title: 'Detailed',
                          description: 'Shows next tasks, desktop link, and focus score.',
                          isSelected: settings.notificationStyle == 'detailed',
                          onTap: () => settings.setNotificationStyle('detailed'),
                        ),
                        const SizedBox(height: 10),
                        _StyleCard(
                          title: 'Silent',
                          description: 'Zero visual popups — subtle vibration only.',
                          isSelected: settings.notificationStyle == 'silent',
                          onTap: () => settings.setNotificationStyle('silent'),
                        ),
                        const SizedBox(height: 22),
                        Text('MODIFIERS',
                            style: SDESFonts.mono(size: 10, color: SDESColors.textMuted, letterSpacing: 1.4)),
                        const SizedBox(height: 10),
                        GlassCard(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('Lockscreen Countdown',
                                        style: SDESFonts.body(size: 13, weight: FontWeight.w600)),
                                  ),
                                  SDESToggle(
                                    value: settings.lockscreenCountdown,
                                    onChanged: (_) => settings.toggleLockscreenCountdown(),
                                  ),
                                ],
                              ),
                              const Divider(),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('Mask Sensitive Names',
                                        style: SDESFonts.body(size: 13, weight: FontWeight.w600)),
                                  ),
                                  SDESToggle(
                                    value: settings.maskSensitive,
                                    onChanged: (_) => settings.toggleMaskSensitive(),
                                  ),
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
          ),
        );
      },
    );
  }
}

class _StyleCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _StyleCard({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      borderColor: isSelected ? SDESColors.cyanLight.withOpacity(0.7) : SDESColors.glassRim,
      glowColor: isSelected ? SDESColors.cyan : null,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 18,
                color: isSelected ? SDESColors.cyanLight : SDESColors.textMuted,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: SDESFonts.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: isSelected ? SDESColors.cyanLight : SDESColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(description, style: SDESFonts.body(size: 12, color: SDESColors.textMuted)),
          ),
        ],
      ),
    );
  }
}
