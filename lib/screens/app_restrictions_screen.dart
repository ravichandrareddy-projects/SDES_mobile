import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/tutorial_provider.dart';
import 'app_picker_screen.dart';
import 'permissions_setup_screen.dart';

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
    return Consumer2<SettingsProvider, SystemPermissionsProvider>(
      builder: (context, settings, perms, _) {
        final filtered = settings.blockedApps
            .where((a) =>
                _query.isEmpty ||
                a.name.toLowerCase().contains(_query.toLowerCase()) ||
                a.packageName.toLowerCase().contains(_query.toLowerCase()))
            .toList();
        final blockedCount = settings.activeBlockedPackages.length;
        final alwaysCount = settings.alwaysBlockedPackages.length;
        final tutorial = context.read<TutorialProvider>();

        final canPop = Navigator.of(context).canPop();
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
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
                            if (canPop) ...[
                              GlassIconButton(
                                icon: Icons.arrow_back_ios_new_rounded,
                                size: 38,
                                iconSize: 16,
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Text(
                                'App Shield',
                                overflow: TextOverflow.ellipsis,
                                style: SDESFonts.display(size: 24, weight: FontWeight.w800),
                              ),
                            ),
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
                        key: tutorial.keyFor('shield_permissions_card'),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                        borderRadius: 16,
                        borderColor: perms.blockingReady
                            ? SDESColors.emerald.withOpacity(0.4)
                            : SDESColors.crimson.withOpacity(0.45),
                        onTap: perms.blockingReady
                            ? null
                            : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
                                ),
                        child: Row(
                          children: [
                            Icon(
                              perms.blockingReady
                                  ? Icons.verified_user_rounded
                                  : Icons.gpp_maybe_rounded,
                              size: 18,
                              color: perms.blockingReady ? SDESColors.emerald : SDESColors.crimson,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                perms.blockingReady
                                    ? 'Shield Ready • FOCUS blocks during timer ($blockedCount) • ALWAYS blocks 24/7 ($alwaysCount)'
                                    : 'Setup 2 permissions (Usage Access + Display Over Apps) so blocked apps lock instantly!',
                                style: SDESFonts.body(
                                  size: 11.5,
                                  weight: FontWeight.w600,
                                  color: perms.blockingReady
                                      ? SDESColors.textSecondary
                                      : SDESColors.crimson,
                                ),
                              ),
                            ),
                            if (!perms.blockingReady)
                              const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: SDESColors.crimson),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        key: tutorial.keyFor('shield_strict_card'),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        borderRadius: 16,
                        borderColor: settings.blockAllDuringFocus
                            ? SDESColors.violet.withOpacity(0.4)
                            : SDESColors.cardBorder,
                        child: Row(
                          children: [
                            const Icon(Icons.lock_rounded, size: 17, color: SDESColors.violet),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Block All Apps During Focus',
                                    style: SDESFonts.body(size: 12.5, weight: FontWeight.w800),
                                  ),
                                  Text(
                                    settings.blockAllDuringFocus
                                        ? 'Strict Whitelist ON — toggle FOCUS off below to allow an app'
                                        : 'Custom mode — only apps toggled ON below are blocked',
                                    style: SDESFonts.body(size: 10.5, color: SDESColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            SDESToggle(
                              value: settings.blockAllDuringFocus,
                              onChanged: (v) => settings.setBlockAllDuringFocus(v),
                              activeColor: SDESColors.violet,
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
                        width: 56,
                        child: Text('FOCUS',
                            style: SDESFonts.mono(size: 9, color: SDESColors.textMuted),
                            textAlign: TextAlign.center),
                      ),
                      SizedBox(
                        width: 56,
                        child: Text('ALWAYS',
                            style: SDESFonts.mono(size: 9, color: SDESColors.crimson),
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
                            SizedBox(
                              width: 52,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SDESToggle(
                                  value: settings.blockAllDuringFocus
                                      ? !settings.isStrictAllowed(app.packageName)
                                      : (app.blockDuringFocus || app.isBlocked),
                                  onChanged: (_) => settings.blockAllDuringFocus
                                      ? settings.toggleStrictAllow(app.packageName)
                                      : settings.toggleFocusBlock(app.name),
                                  activeColor: SDESColors.violet,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 52,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SDESToggle(
                                  value: app.blockAlways,
                                  onChanged: (_) => settings.toggleAlwaysBlock(app.packageName),
                                  activeColor: SDESColors.crimson,
                                ),
                              ),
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
        ),
        );
      },
    );
  }
}
