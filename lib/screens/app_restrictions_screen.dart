import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';

class AppRestrictionsScreen extends StatefulWidget {
  const AppRestrictionsScreen({super.key});

  @override
  State<AppRestrictionsScreen> createState() => _AppRestrictionsScreenState();
}

class _AppRestrictionsScreenState extends State<AppRestrictionsScreen> {
  final _search = TextEditingController();
  String _query = '';

  Color _appIconColor(String type) {
    switch (type) {
      case 'instagram': return const Color(0xFFE1306C);
      case 'youtube': return const Color(0xFFFF0000);
      case 'tiktok': return Colors.black;
      case 'twitter': return const Color(0xFF1DA1F2);
      case 'reddit': return const Color(0xFFFF4500);
      case 'netflix': return const Color(0xFFE50914);
      case 'snapchat': return const Color(0xFFFFFC00);
      case 'discord': return const Color(0xFF5865F2);
      case 'whatsapp': return const Color(0xFF25D366);
      case 'telegram': return const Color(0xFF0088CC);
      default: return SDESColors.violet;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        final filtered = settings.blockedApps.where((a) => _query.isEmpty || a.name.toLowerCase().contains(_query.toLowerCase())).toList();
        final blockedCount = settings.blockedApps.where((a) => a.isBlocked).length;

        return CosmicBackground(
          primaryGlowColor: SDESColors.crimson,
          child: SafeArea(
            child: Column(
              children: [
                const SDESStatusBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('App Restrictions', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 22, fontWeight: FontWeight.w800, color: SDESColors.textPrimary)),
                          const Spacer(),
                          SDESBadge(text: '$blockedCount BLOCKED', color: SDESColors.crimson, fontSize: 8),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Enforcement banner
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: SDESColors.violet.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SDESColors.borderViolet),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_rounded, size: 14, color: SDESColors.violet),
                            SizedBox(width: 8),
                            Text('Hardware-level enforcement active during Focus sessions', style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Search
                      TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Search apps...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: SDESColors.textMuted),
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          filled: true,
                          fillColor: SDESColors.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.borderSlate)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SDESColors.cyan)),
                        ),
                      ),
                    ],
                  ),
                ),
                // Header row
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      SizedBox(width: 48),
                      Expanded(child: Text('App', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9, color: SDESColors.textMuted, letterSpacing: 1))),
                      SizedBox(width: 8),
                      SizedBox(width: 56, child: Text('Block', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9, color: SDESColors.textMuted, letterSpacing: 1), textAlign: TextAlign.center)),
                      SizedBox(width: 56, child: Text('Focus', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9, color: SDESColors.textMuted, letterSpacing: 1), textAlign: TextAlign.center)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filtered.length + 1,
                    itemBuilder: (context, i) {
                      if (i == filtered.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: SDESButton(label: 'Add App', icon: Icons.add_rounded, isOutlined: true, onTap: () {}),
                        );
                      }
                      final app = filtered[i];
                      final color = _appIconColor(app.iconType);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: SDESColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: app.isBlocked ? SDESColors.crimson.withOpacity(0.3) : SDESColors.borderSlate),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                              child: Center(
                                child: Text(app.name[0], style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(app.name, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: SDESColors.textPrimary)),
                                  Text(app.packageName, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 8, color: SDESColors.textMuted)),
                                ],
                              ),
                            ),
                            SDESToggle(value: app.isBlocked, onChanged: (_) => settings.toggleAppBlock(app.name), activeColor: SDESColors.crimson),
                            SDESToggle(value: app.blockDuringFocus, onChanged: (_) => settings.toggleFocusBlock(app.name), activeColor: SDESColors.violet),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
