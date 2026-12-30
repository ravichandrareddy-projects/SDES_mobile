import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/settings_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/user_profile_provider.dart';
import '../theme/sdes_theme.dart';
import 'main_navigation.dart';
import 'connection_center_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final bool addLaptop;
  const OnboardingScreen({super.key, this.addLaptop = false});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final name = TextEditingController(), goal = TextEditingController();
  bool social = false, laptop = false, extension = false, details = false, busy = false;
  @override
  void initState() {
    super.initState();
    final profile = context.read<UserProfileProvider>();
    final settings = context.read<SettingsProvider>();
    social = settings.socialOnly;
    laptop = widget.addLaptop || settings.useDesktopCompanion;
    details = widget.addLaptop;
    extension = settings.useBrowserExtension;
    if (profile.name != 'Warrior') name.text = profile.name;
    goal.text = profile.goal;
  }

  @override
  void dispose() {
    name.dispose();
    goal.dispose();
    super.dispose();
  }

  Future<void> finish() async {
    if (busy) return;
    final profile = context.read<UserProfileProvider>();
    final settings = context.read<SettingsProvider>();
    final schedule = context.read<ScheduleProvider>();
    if (schedule.current(DateTime.now()) != null &&
        (social != settings.socialOnly || (!laptop && settings.useDesktopCompanion))) {
      final stop = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('End the current session?'),
                  content: const Text(
                      'Switching modes stops your current timer. Your saved plans and reports stay on this phone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep timer')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true), child: const Text('Stop and switch')),
                  ]));
      if (!mounted || stop != true) return;
      await schedule.stopCurrent();
      if (!mounted) return;
    }
    setState(() => busy = true);
    if (!social) {
      if (name.text.trim().isNotEmpty) await profile.setName(name.text.trim());
      await profile.setGoal(goal.text.trim());
    }
    await settings.choosePurpose(socialOnly: social, laptop: laptop, extension: extension);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sdes_onboarding_v5_done', true);
    if (!mounted) return;
    if (Navigator.canPop(context)) {
      final nav = Navigator.of(context);
      nav.pop();
      if (!social && laptop) nav.push(MaterialPageRoute(builder: (_) => const ConnectionCenterScreen()));
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainNavigation(openPairing: !social && laptop)), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final canClose = Navigator.canPop(context);
    return PopScope<Object?>(
        canPop: !details && !busy,
        onPopInvokedWithResult: (done, _) {
          if (!done && details && !busy) setState(() => details = false);
        },
        child: Scaffold(
            backgroundColor: const Color(0xfff5f5fc),
            body: SafeArea(
                child: Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 18, 8),
                  child: Row(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.asset('assets/logo.png', width: 36, height: 36)),
                    const SizedBox(width: 10),
                    Text('SDOES', style: SDESFonts.display(size: 19, weight: FontWeight.w800)),
                    const Spacer(),
                    if (details || canClose)
                      IconButton(
                          tooltip: 'Back',
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: busy ? null : () => Navigator.maybePop(context)),
                  ])),
              Expanded(
                  child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: ListView(
                          key: ValueKey(details),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                          children: [
                            Text(details ? 'YOUR SETUP' : 'MAKE IT YOURS',
                                style: SDESFonts.mono(
                                    size: 12,
                                    color: SDESColors.violet,
                                    weight: FontWeight.w700,
                                    letterSpacing: 1.6)),
                            const SizedBox(height: 9),
                            Text(details ? 'What’s your goal?' : 'Why use SDOES?',
                                style: SDESFonts.display(size: 30, weight: FontWeight.w800)),
                            const SizedBox(height: 10),
                            Text(
                                details
                                    ? 'Keep your goal on Home. Choose where you want to focus.'
                                    : 'Choose how you want to use SDOES. You can switch anytime in More.',
                                style:
                                    SDESFonts.body(size: 15, height: 1.45, color: SDESColors.textSecondary)),
                            const SizedBox(height: 24),
                            if (!details) ...[
                              option(
                                  true,
                                  'Social media control',
                                  'Pick distracting apps and pause them for a while. Just your phone.',
                                  Icons.notifications_paused_rounded),
                              const SizedBox(height: 14),
                              option(
                                  false,
                                  'Goals & discipline',
                                  'Control social apps, plan focus sessions and build a streak. Add a laptop if you like.',
                                  Icons.flag_rounded),
                              if (social)
                                Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Text(
                                        'Goal schedules and laptop sync pause in this mode. Always-blocked apps stay locked.',
                                        style: SDESFonts.body(
                                            size: 13, height: 1.45, color: SDESColors.textSecondary))),
                            ] else ...[
                              field(goal, 'My goal', 'Learn Python', Icons.flag_outlined),
                              const SizedBox(height: 12),
                              field(name, 'Name (optional)', 'Your name', Icons.person_outline_rounded),
                              const SizedBox(height: 22),
                              Text('Where will you focus?', style: SDESFonts.display(size: 18)),
                              const SizedBox(height: 10),
                              device(false, 'Just this phone', Icons.phone_android_rounded),
                              const SizedBox(height: 10),
                              device(true, 'Phone + laptop', Icons.devices_rounded),
                              if (laptop) ...[
                                SwitchListTile.adaptive(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('I use the browser extension'),
                                    value: extension,
                                    onChanged: (v) => setState(() => extension = v)),
                                Text(
                                    'Open Mobile Companion on your laptop and scan its QR code on the same Wi-Fi. You can pair later from More.',
                                    style: SDESFonts.body(
                                        size: 14, height: 1.45, color: SDESColors.textSecondary))
                              ],
                            ],
                          ]))),
              Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
                  child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xff5444d2)),
                          onPressed: busy
                              ? null
                              : () {
                                  if (!social && !details) {
                                    setState(() => details = true);
                                  } else {
                                    finish();
                                  }
                                },
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(busy
                              ? 'Saving…'
                              : social
                                  ? 'Open social controls'
                                  : !details
                                      ? 'Continue'
                                      : laptop
                                          ? 'Set up laptop'
                                          : 'Start on my phone'))))
            ]))));
  }

  Widget field(TextEditingController ctrl, String label, String hint, IconData icon) => TextField(
      controller: ctrl,
      maxLength: 80,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)));

  Widget device(bool both, String title, IconData icon) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: laptop == both ? SDESColors.violet : Colors.transparent, width: 2)),
          onTap: () => setState(() => laptop = both),
          leading: Icon(icon, color: SDESColors.violet),
          title: Text(title, style: SDESFonts.body(size: 15, weight: FontWeight.w700)),
          trailing: Icon(laptop == both ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: SDESColors.violet)));
  Widget option(bool value, String title, String description, IconData icon) {
    final picked = social == value;
    final accent = value ? const Color(0xff096c60) : const Color(0xff5444d2);
    return Semantics(
        selected: picked,
        button: true,
        child: GestureDetector(
            onTap: () => setState(() => social = value),
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 210),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: picked ? accent : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                          color: accent.withValues(alpha: picked ? .15 : .04),
                          blurRadius: 18,
                          offset: const Offset(0, 7))
                    ]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                            color:
                                picked ? Colors.white.withValues(alpha: .16) : accent.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(16)),
                        child: Icon(icon, color: picked ? Colors.white : accent, size: 27)),
                    const Spacer(),
                    Icon(picked ? Icons.check_circle : Icons.circle_outlined,
                        color: picked ? Colors.white : Colors.black26)
                  ]),
                  const SizedBox(height: 15),
                  Text(title,
                      style: SDESFonts.display(
                          size: 21, weight: FontWeight.w800, color: picked ? Colors.white : SDESColors.ink)),
                  const SizedBox(height: 5),
                  Text(description,
                      style: SDESFonts.body(
                          size: 14, height: 1.42, color: picked ? Colors.white : SDESColors.textSecondary))
                ]))));
  }
}
