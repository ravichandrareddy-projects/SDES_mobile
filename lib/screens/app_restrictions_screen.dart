import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';
import 'app_picker_screen.dart';

class AppRestrictionsScreen extends StatefulWidget {
  const AppRestrictionsScreen({super.key});

  @override
  State<AppRestrictionsScreen> createState() => _AppRestrictionsScreenState();
}

class _AppRestrictionsScreenState extends State<AppRestrictionsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Color _appIconColor(String type) {
    switch (type) {
      case 'instagram':
        return const Color(0xFFE1306C);
      case 'youtube':
        return const Color(0xFFFF0000);
      case 'tiktok':
        return const Color(0xFF1F2937);
      case 'twitter':
        return const Color(0xFF1DA1F2);
      case 'reddit':
        return const Color(0xFFFF4500);
      case 'netflix':
        return const Color(0xFFE50914);
      case 'snapchat':
        return const Color(0xFFEAB308);
      case 'discord':
        return const Color(0xFF5865F2);
      case 'whatsapp':
        return const Color(0xFF25D366);
      case 'telegram':
        return const Color(0xFF0088CC);
      default:
        return SDESColors.violet;
    }
  }

  Future<void> _addInstalledApps(BuildContext context, SettingsProvider settings) async {
    final current = settings.blockedApps.map((a) => a.packageName).toList();
    final picked = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(builder: (_) => AppPickerScreen(initialSelected: current)),
    );
    if (picked != null && picked.isNotEmpty) {
      settings.mergePickedPackages(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        final filtered = settings.blockedApps
            .where((a) =>
                _query.isEmpty ||
                a.name.toLowerCase().contains(_query.toLowerCase()) ||
                a.packageName.toLowerCase().contains(_query.toLowerCase()))
            .toList();
        final blockedCount = settings.blockedApps.where((a) => a.isBlocked).length;

        return CosmicBackground(
          primaryGlowColor: SDESColors.crimson,
          secondaryGlowColor: SDESColors.violet,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('App Shield', style: SDESFonts.display(size: 25, weight: FontWeight.w800)),
                          const Spacer(),
                          GlassIconButton(
                            icon: settings.scanningApps
                                ? Icons.hourglass_top_rounded
                                : Icons.refresh_rounded,
                            size: 36,
                            iconSize: 16,
                            onTap: settings.scanningApps
                                ? null
                                : () => settings.scanInstalledAppsInBackground(force: true),
                          ),
                          const SizedBox(width: 8),
                          SDESBadge(text: '$blockedCount BLOCKED', color: SDESColors.crimson, fontSize: 9),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                        borderRadius: 15,
                        borderColor: SDESColors.violet.withOpacity(0.35),
                        child: Row(
                          children: [
                            const Icon(Icons.shield_rounded, size: 15, color: SDESColors.violetLight),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Blocked apps are intercepted automatically during Focus & Laptop-Strict sessions',
                                style: SDESFonts.body(size: 11, color: SDESColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                        style: SDESFonts.body(size: 13),
                        decoration: const InputDecoration(
                          hintText: 'Search apps…',
                          prefixIcon: Icon(Icons.search_rounded, size: 18, color: SDESColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      const SizedBox(width: 48),
                      Expanded(
                        child: Text('APP', style: SDESFonts.mono(size: 9, color: SDESColors.textMuted)),
                      ),
                      SizedBox(
                        width: 54,
                        child: Text('BLOCK',
                            style: SDESFonts.mono(size: 9, color: SDESColors.textMuted),
                            textAlign: TextAlign.center),
                      ),
                      SizedBox(
                        width: 54,
                        child: Text('FOCUS',
                            style: SDESFonts.mono(size: 9, color: SDESColors.textMuted),
                            textAlign: TextAlign.center),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 120),
                    itemCount: filtered.length + 1,
                    itemBuilder: (context, i) {
                      if (i == filtered.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: SDESButton(
                            label: 'ADD INSTALLED APP',
                            icon: Icons.add_rounded,
                            isOutlined: true,
                            onTap: () => _addInstalledApps(context, settings),
                          ),
                        );
                      }
                      final app = filtered[i];
                      final color = _appIconColor(app.iconType);
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                        borderRadius: 18,
                        borderColor: app.isBlocked
                            ? SDESColors.crimson.withOpacity(0.38)
                            : SDESColors.glassRim,
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withOpacity(0.2)),
                              ),
                              child: Center(
                                child: Text(
                                  app.name.isEmpty ? '?' : app.name[0].toUpperCase(),
                                  style: SDESFonts.display(size: 15, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(app.name, style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
                                  Text(
                                    app.packageName,
                                    style: SDESFonts.mono(size: 8.5, color: SDESColors.textMuted),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SDESToggle(
                              value: app.isBlocked,
                              onChanged: (_) => settings.toggleAppBlock(app.name),
                              activeColor: SDESColors.crimson,
                            ),
                            SDESToggle(
                              value: app.blockDuringFocus,
                              onChanged: (_) => settings.toggleFocusBlock(app.name),
                              activeColor: SDESColors.violetLight,
                            ),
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
