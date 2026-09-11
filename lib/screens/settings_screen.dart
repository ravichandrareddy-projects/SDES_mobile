import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/settings_provider.dart';
import '../providers/user_profile_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'permissions_setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<SettingsProvider, UserProfileProvider>(
      builder: (context, settings, profile, _) {
        return Scaffold(backgroundColor: SDESColors.bg, body: CosmicBackground(
          child: SafeArea(
            child: Column(
              children: [
                const SDESStatusBar(),
                // Header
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
                      const Text('Settings', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    children: [
                      _SectionTitle(title: 'MY PROFILE'),
                      GlassCard(
                        child: Column(
                          children: [
                            // Avatar + name row
                            Row(
                              children: [
                                Container(
                                  width: 52, height: 52,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [SDESColors.violet, SDESColors.cyan]),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Center(
                                    child: Text(profile.initials, style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(profile.name, style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 16, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                                      if (profile.age > 0)
                                        Text('Age ${profile.age}', style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: SDESColors.textMuted)),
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
                              onSave: (v) => profile.setName(v),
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
                              label: 'Daily Goal',
                              value: profile.goal,
                              hint: 'e.g. Complete 3 deep work sessions',
                              onSave: (v) => profile.setGoal(v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'FOCUS PARAMETERS'),
                      GlassCard(
                        child: Column(
                          children: [
                            _SettingRow(
                              label: 'Focus Duration (min)',
                              value: settings.focusDurationMinutes.toString(),
                              onTap: () {},
                            ),
                            const Divider(),
                            _SettingRow(
                              label: 'Break Duration (min)',
                              value: settings.breakDurationMinutes.toString(),
                              onTap: () {},
                            ),
                            const Divider(),
                            _SettingToggle(
                              label: 'Auto-start Breaks',
                              value: settings.autoStartBreak,
                              onChanged: (_) => settings.toggleAutoStartBreak(),
                            ),
                            const Divider(),
                            _SettingToggle(
                              label: 'Auto-start Focus',
                              value: settings.autoStartFocus,
                              onChanged: (_) => settings.toggleAutoStartFocus(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'ENFORCEMENT'),
                      GlassCard(
                        child: Column(
                          children: [
                            _SettingRow(
                              label: 'Enforcement Level',
                              value: settings.enforceLevel.toUpperCase(),
                              valueColor: SDESColors.violet,
                              onTap: () {},
                            ),
                            const Divider(),
                            _SettingToggle(
                              label: 'Mask Sensitive Tasks',
                              value: settings.maskSensitive,
                              onChanged: (_) => settings.toggleMaskSensitive(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'PERMISSIONS (1-TAP ENABLE)'),
                      Consumer<SystemPermissionsProvider>(
                        builder: (context, perms, _) => GlassCard(
                          child: Column(
                            children: [
                              _PermissionRow(
                                label: 'Notification Access',
                                isGranted: perms.notification,
                                onTap: () async {
                                  await perms.openNotification();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Overlay Permission',
                                isGranted: perms.overlay,
                                onTap: () async {
                                  await perms.openOverlay();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Accessibility (Blocking)',
                                isGranted: perms.accessibility,
                                onTap: () async {
                                  await perms.openAccessibility();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Device Admin',
                                isGranted: perms.deviceAdmin,
                                onTap: () async {
                                  await perms.openDeviceAdmin();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Battery Unrestricted',
                                isGranted: perms.battery,
                                onTap: () async {
                                  await perms.openBattery();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Exact Alarms',
                                isGranted: perms.exactAlarm,
                                onTap: () async {
                                  await perms.openExactAlarm();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              _PermissionRow(
                                label: 'Usage Access',
                                isGranted: perms.usage,
                                onTap: () async {
                                  await perms.openUsage();
                                  await Future.delayed(
                                      const Duration(milliseconds: 800));
                                  await perms.refresh();
                                },
                              ),
                              const Divider(),
                              InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const PermissionsSetupScreen()),
                                  );
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                          child: Text('Open Permission Steps',
                                              style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      SDESColors.textPrimary))),
                                      Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 12,
                                          color: SDESColors.textMuted),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'DISPLAY & FEEDBACK'),
                      GlassCard(
                        child: Column(
                          children: [
                            _SettingToggle(label: 'Ambient Animations', value: settings.ambientAnimations, onChanged: settings.setAmbientAnimations),
                            const Divider(),
                            _SettingToggle(label: 'Haptic Feedback', value: settings.hapticFeedback, onChanged: settings.setHapticFeedback),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      SDESButton(
                        label: 'SAVE SETTINGS',
                        icon: Icons.save_rounded,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Settings saved successfully'),
                              backgroundColor: SDESColors.emerald,
                              duration: Duration(seconds: 2),
                            ),
                          );
                          Navigator.pop(context);
                        },
                      ),
                      const SizedBox(height: 32),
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

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, fontWeight: FontWeight.w600, color: SDESColors.textMuted, letterSpacing: 1.5)),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback onTap;

  const _SettingRow({required this.label, required this.value, this.valueColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary))),
            Text(value, style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 11, color: valueColor ?? SDESColors.textSecondary)),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary))),
          SDESToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String label;
  final bool isGranted;
  final VoidCallback onTap;

  const _PermissionRow({required this.label, required this.isGranted, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary))),
            SDESBadge(
              text: isGranted ? 'GRANTED' : 'REQUIRED',
              color: isGranted ? SDESColors.emerald : SDESColors.amber,
              fontSize: 8,
            ),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(widget.label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textPrimary)),
          ),
          Expanded(
            child: TextField(
              controller: _ctrl,
              keyboardType: widget.keyboardType,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textSecondary),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: widget.onSave,
              onEditingComplete: () => widget.onSave(_ctrl.text),
            ),
          ),
        ],
      ),
    );
  }
}

