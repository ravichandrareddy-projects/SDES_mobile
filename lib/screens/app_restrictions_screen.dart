import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/tutorial_provider.dart';
import 'app_picker_screen.dart';
import 'permissions_setup_screen.dart';
import 'screen_time_screen.dart';

class AppRestrictionsScreen extends StatelessWidget {
  const AppRestrictionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) return const ScreenTimeScreen();
    final settings = context.watch<SettingsProvider>();
    final perms = context.watch<SystemPermissionsProvider>();
    final tutorial = context.read<TutorialProvider>();
    final always = settings.alwaysBlockedPackages.length;
    final compact = MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom < 510;
    return Scaffold(
      resizeToAvoidBottomInset: Navigator.canPop(context),
      backgroundColor: SDESColors.bg,
      appBar: AppBar(
        title: Text('App Shield', style: SDESFonts.display(size: 23, weight: FontWeight.w800)),
        actions: [
          IconButton(
              tooltip: 'Refresh apps',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => settings.scanInstalledAppsInBackground(force: true)),
          IconButton(
            key: tutorial.keyFor('shield_permissions_card'),
            tooltip: 'Shield permissions',
            icon: Icon(perms.blockingReady ? Icons.verified_user_outlined : Icons.gpp_maybe_outlined,
                color: perms.blockingReady ? SDESColors.cyan : SDESColors.crimson),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PermissionsSetupScreen())),
          ),
        ],
      ),
      body: SafeArea(
          bottom: false,
          child: Column(children: [
            if (!compact) ...[
              Card(
                key: tutorial.keyFor('shield_strict_card'),
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: SwitchListTile.adaptive(
                  title: Text('Block all during focus',
                      style: SDESFonts.body(size: 16, weight: FontWeight.w700)),
                  subtitle: Text(
                      settings.blockAllDuringFocus
                          ? 'Uncheck apps to allow them. New apps are blocked.'
                          : 'Only checked apps are blocked during focus.',
                      style: SDESFonts.body(size: 13, color: SDESColors.textSecondary)),
                  value: settings.blockAllDuringFocus,
                  onChanged: settings.setBlockAllDuringFocus,
                ),
              ),
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(children: [
                    const Icon(Icons.lock_outline, size: 16, color: SDESColors.crimson),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                            always == 0
                                ? 'Tap a lock to keep an app blocked after Stop.'
                                : '$always always blocked, even after Stop.',
                            style: SDESFonts.body(size: 12, color: SDESColors.textSecondary))),
                  ])),
            ],
            Expanded(
                child: AppChoices(
                    selected: settings.blocksInFocus,
                    onChange: settings.setFocusSelection,
                    showAlways: true)),
          ])),
    );
  }
}
