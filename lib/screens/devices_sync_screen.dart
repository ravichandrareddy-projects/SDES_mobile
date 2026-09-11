import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';

class DevicesSyncScreen extends StatelessWidget {
  const DevicesSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateProvider>(
      builder: (context, app, _) {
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
                      const Text('Ecosystem', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                      const Spacer(),
                      SDESBadge(text: app.syncStatus, color: app.isConnected ? SDESColors.emerald : SDESColors.textMuted, fontSize: 8),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    children: [
                      // Desktop node
                      GlassCard(
                        child: Row(
                          children: [
                            Container(
                              width: 48, height: 48,
                              decoration: BoxDecoration(color: SDESColors.cyan.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.desktop_windows_rounded, color: SDESColors.cyan),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('SDES Desktop', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 16, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                                  Text(app.serverIp, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 11, color: SDESColors.textMuted)),
                                ],
                              ),
                            ),
                            SDESButton(label: 'SYNC NOW', isSmall: true, onTap: () {}),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Mobile node
                      GlassCard(
                        child: Row(
                          children: [
                            Container(
                              width: 48, height: 48,
                              decoration: BoxDecoration(color: SDESColors.violet.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.smartphone_rounded, color: SDESColors.violet),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('This Device', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 16, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                                  Text('Companion Active', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 11, color: SDESColors.textMuted)),
                                ],
                              ),
                            ),
                            SDESBadge(text: 'CONNECTED', color: SDESColors.emerald, fontSize: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: TextEditingController(text: app.serverIp),
                        style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 13, color: SDESColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Desktop IP Address',
                          prefixIcon: Icon(Icons.lan_rounded, color: SDESColors.textMuted),
                        ),
                        onSubmitted: (v) => app.setServerIp(v),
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
