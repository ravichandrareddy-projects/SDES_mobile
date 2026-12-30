import 'testing_tab.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';
import '../providers/user_profile_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/focus_provider.dart';
import 'permissions_setup_screen.dart';
import 'supabase_login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickMinutes(
    BuildContext context, {
    required String title,
    required List<int> options,
    required int current,
    required ValueChanged<int> onPicked,
  }) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border.all(color: SDESColors.cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: SDESFonts.display(size: 18, weight: FontWeight.w800, color: SDESColors.ink)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: options.map((m) {
                    return GlassChip(
                      label: '$m min',
                      selected: m == current,
                      accent: SDESColors.violet,
                      onTap: () {
                        onPicked(m);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickEnforcement(
    BuildContext context,
    SettingsProvider settings,
    FocusProvider focus,
  ) async {
    const levels = ['soft', 'normal', 'strict', 'hardcore'];
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border.all(color: SDESColors.cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enforcement Level',
                    style: SDESFonts.display(size: 18, weight: FontWeight.w800, color: SDESColors.ink)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: levels.map((lvl) {
                    return GlassChip(
                      label: lvl.toUpperCase(),
                      selected: settings.enforceLevel == lvl,
                      accent: lvl == 'hardcore' ? SDESColors.crimson : SDESColors.violetLight,
                      onTap: () {
                        settings.setEnforceLevel(lvl);
                        final mapped = EnforcementLevel.values.firstWhere(
                          (e) => e.name == lvl,
                          orElse: () => EnforcementLevel.strict,
                        );
                        focus.setEnforcementLevel(mapped);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<SettingsProvider, UserProfileProvider, FocusProvider>(
      builder: (context, settings, profile, focus, _) {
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
                          onTap: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 12),
                        Text('Settings', style: SDESFonts.display(size: 21, weight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Expanded(
                      child: DefaultTabController(
                          length: 2,
                          child: Builder(builder: (context) {
                            final tabs = DefaultTabController.of(context);
                            return ListenableBuilder(
                                listenable: tabs,
                                builder: (context, child) => PopScope<Object?>(
                                      canPop: tabs.index == 0,
                                      onPopInvokedWithResult: (popped, _) {
                                        if (!popped && tabs.index != 0) tabs.animateTo(0);
                                      },
                                      child: child!,
                                    ),
                                child: Column(children: [
                                  const TabBar(tabs: [Tab(text: 'Preferences'), Tab(text: 'Testing')]),
                                  Expanded(
                                      child: TabBarView(
                                          physics: const NeverScrollableScrollPhysics(),
                                          children: [
                                        ListView(
                                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                                          children: [
                                            const _SectionTitle(title: 'MY PROFILE'),
                                            GlassCard(
                                              child: Column(
                                                children: [
                                                  Row(
                                                    children: [
                                                      Container(
                                                        width: 52,
                                                        height: 52,
                                                        decoration: BoxDecoration(
                                                          gradient: SDESColors.violetCyanGradient,
                                                          borderRadius: BorderRadius.circular(17),
                                                          border: Border.all(
                                                              color: Colors.white.withOpacity(0.25)),
                                                        ),
                                                        child: Center(
                                                          child: Text(
                                                            profile.initials,
                                                            style: SDESFonts.display(
                                                                size: 20, color: Colors.white),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 14),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(profile.name,
                                                                style: SDESFonts.display(
                                                                    size: 16, weight: FontWeight.w700)),
                                                            if (profile.age > 0)
                                                              Text('Age ${profile.age}',
                                                                  style: SDESFonts.body(
                                                                      size: 12, color: SDESColors.textMuted)),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const Divider(height: 24),
                                                  _ProfileField(
                                                    label: 'Name',
                                                    value: profile.name == 'Warrior' ? '' : profile.name,
                                                    hint: 'Your name',
                                                    onSave: profile.setName,
                                                  ),
                                                  const Divider(),
                                                  _ProfileField(
                                                    label: 'Age',
                                                    value: profile.age > 0 ? profile.age.toString() : '',
                                                    hint: 'Your age',
                                                    keyboardType: TextInputType.number,
                                                    onSave: (v) => profile.setAge(int.tryParse(v) ?? 0),
                                                  ),
                                                  const Divider(),
                                                  _ProfileField(
                                                    label: 'Goal',
                                                    value: profile.goal,
                                                    hint: 'e.g. Complete 3 deep work sessions',
                                                    onSave: profile.setGoal,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            const _SectionTitle(title: 'SDOES ACCOUNT'),
                                            GlassCard(
                                              child: _SettingRow(
                                                label: 'Supabase Login (Google / Email)',
                                                value: 'Sign In',
                                                onTap: () => Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => const SupabaseLoginScreen(),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            const _SectionTitle(title: 'FOCUS PARAMETERS'),
                                            GlassCard(
                                              child: Column(
                                                children: [
                                                  _SettingRow(
                                                    label: 'Default Focus Duration',
                                                    value: '${settings.focusDurationMinutes} min',
                                                    onTap: () => _pickMinutes(
                                                      context,
                                                      title: 'Default Focus Duration',
                                                      options: const [25, 45, 50, 60, 90, 120],
                                                      current: settings.focusDurationMinutes,
                                                      onPicked: settings.setFocusDuration,
                                                    ),
                                                  ),
                                                  const Divider(),
                                                  _SettingRow(
                                                    label: 'Default Break Duration',
                                                    value: '${settings.breakDurationMinutes} min',
                                                    onTap: () => _pickMinutes(
                                                      context,
                                                      title: 'Default Break Duration',
                                                      options: const [5, 10, 15, 20, 30],
                                                      current: settings.breakDurationMinutes,
                                                      onPicked: settings.setBreakDuration,
                                                    ),
                                                  ),
                                                  const Divider(),
                                                  _SettingToggle(
                                                    label: 'Read scores aloud in SDOES',
                                                    value: settings.speakResults,
                                                    onChanged: settings.setSpeakResults,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            const _SectionTitle(title: 'ENFORCEMENT & PERMISSIONS'),
                                            GlassCard(
                                              child: Column(
                                                children: [
                                                  _SettingRow(
                                                    label: 'Enforcement Level',
                                                    value: settings.enforceLevel.toUpperCase(),
                                                    valueColor: SDESColors.violetLight,
                                                    onTap: () => _pickEnforcement(context, settings, focus),
                                                  ),
                                                  const Divider(),
                                                  _SettingToggle(
                                                    label: 'Mask Sensitive Tasks',
                                                    value: settings.maskSensitive,
                                                    onChanged: (_) => settings.toggleMaskSensitive(),
                                                  ),
                                                  const Divider(),
                                                  Consumer<SystemPermissionsProvider>(
                                                    builder: (context, perms, _) => _SettingRow(
                                                      label: 'Shield Permissions Manager',
                                                      value: '${perms.grantedCount}/${perms.totalCount}',
                                                      valueColor: perms.blockingReady
                                                          ? SDESColors.emerald
                                                          : SDESColors.amber,
                                                      onTap: () => Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                            builder: (_) => const PermissionsSetupScreen()),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            const _SectionTitle(title: 'DISPLAY & FEEDBACK'),
                                            GlassCard(
                                              child: Column(
                                                children: [
                                                  _SettingToggle(
                                                    label: 'Ambient Animations',
                                                    value: settings.ambientAnimations,
                                                    onChanged: settings.setAmbientAnimations,
                                                  ),
                                                  const Divider(),
                                                  _SettingToggle(
                                                    label: 'Haptic Feedback',
                                                    value: settings.hapticFeedback,
                                                    onChanged: settings.setHapticFeedback,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 26),
                                            SDESButton(
                                              label: 'DONE',
                                              icon: Icons.check_rounded,
                                              onTap: () {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(
                                                    content: Text('All settings saved automatically!'),
                                                    duration: Duration(seconds: 2),
                                                  ),
                                                );
                                                Navigator.pop(context);
                                              },
                                            ),
                                          ],
                                        ),
                                        const TestingTab(),
                                      ])),
                                ]));
                          }))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: SDESFonts.mono(
            size: 10, weight: FontWeight.w700, color: SDESColors.textMuted, letterSpacing: 1.5),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback onTap;

  const _SettingRow({
    required this.label,
    required this.value,
    this.valueColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: SDESFonts.body(size: 13, weight: FontWeight.w600))),
            Text(
              value,
              style: SDESFonts.mono(
                  size: 11, color: valueColor ?? SDESColors.textSecondary, weight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: SDESColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingToggle({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: SDESFonts.body(size: 13, weight: FontWeight.w600))),
          SDESToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ProfileField extends StatefulWidget {
  final String label;
  final String value;
  final String hint;
  final TextInputType keyboardType;
  final Function(String) onSave;

  const _ProfileField({
    required this.label,
    required this.value,
    required this.hint,
    this.keyboardType = TextInputType.text,
    required this.onSave,
  });

  @override
  State<_ProfileField> createState() => _ProfileFieldState();
}

class _ProfileFieldState extends State<_ProfileField> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(widget.label, style: SDESFonts.body(size: 13, weight: FontWeight.w600)),
          ),
          Expanded(
            child: TextField(
              controller: _ctrl,
              keyboardType: widget.keyboardType,
              style: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
              decoration: InputDecoration(
                hintText: widget.hint,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: widget.onSave,
              onSubmitted: widget.onSave,
            ),
          ),
        ],
      ),
    );
  }
}
