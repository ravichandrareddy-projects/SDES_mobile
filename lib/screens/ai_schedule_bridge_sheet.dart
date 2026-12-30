import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../services/ai_schedule_bridge.dart';
import '../services/desktop_sync_service.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/app_state.dart';
import '../providers/cloud_auth_provider.dart';
import 'connection_center_screen.dart';

/// Curved Liquid Glass 5-LLM External AI Schedule Bridge (Zero API Key Needed).
class AiScheduleBridgeSheet extends StatefulWidget {
  const AiScheduleBridgeSheet({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AiScheduleBridgeSheet()),
    );
  }

  @override
  State<AiScheduleBridgeSheet> createState() => _AiScheduleBridgeSheetState();
}

class _AiScheduleBridgeSheetState extends State<AiScheduleBridgeSheet> {
  ExternalLlmOption _selectedLlm = kExternalLlmOptions.first;
  final Set<String> _selectedTopics = {};
  final TextEditingController _hoursCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _pasteCtrl = TextEditingController();

  bool _showPromptPreview = false;
  bool _replaceToday = true;
  bool _applying = false;
  int _selectedPlanIndex = 0;
  AiBridgeParseResult? _parsed;

  @override
  void dispose() {
    _hoursCtrl.dispose();
    _noteCtrl.dispose();
    _pasteCtrl.dispose();
    super.dispose();
  }

  String _buildPrompt(
    AppStateProvider appState,
    SettingsProvider settings,
    CloudAuthProvider cloud,
  ) {
    final mobileApps = settings.installedApps
        .map((a) => '${a.name} (${a.packageName})')
        .toList();
    final mobileOnly = settings.isMobileOnly;
    final desktopApps = mobileOnly
        ? const <String>[]
        : (appState.desktopInstalledApps.isNotEmpty
            ? appState.desktopInstalledApps
            : cloud.cloudDesktopApps);
    return AiScheduleBridge.buildMasterPrompt(
      llmName: _selectedLlm.name,
      selectedTopics: _selectedTopics.toList(),
      dailyHoursNote: _hoursCtrl.text,
      customNote: _noteCtrl.text,
      desktopApps: desktopApps,
      mobileApps: mobileApps,
      mobileOnly: mobileOnly,
    );
  }

  Future<void> _copyPromptAndOpen(
    ExternalLlmOption llm,
    AppStateProvider appState,
    SettingsProvider settings,
    CloudAuthProvider cloud,
  ) async {
    setState(() => _selectedLlm = llm);
    await Clipboard.setData(ClipboardData(text: _buildPrompt(appState, settings, cloud)));

    final uri = Uri.parse(llm.url);
    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          launched
              ? 'SDOES prompt copied! Paste in ${llm.name} (it won\'t auto-send) & pick a plan.'
              : 'SDOES prompt copied! Open ${llm.url} in your browser and paste it.',
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clipboard is empty.')),
      );
      return;
    }
    _pasteCtrl.text = text;
    _onPasteChanged(text);
  }

  void _onPasteChanged(String value) {
    setState(() {
      _selectedPlanIndex = 0;
      _parsed = value.trim().isEmpty
          ? null
          : AiScheduleBridge.parsePastedSchedule(value);
    });
  }

  Future<void> _applySelectedPlan() async {
    final plans = _parsed?.plans ?? const [];
    if (plans.isEmpty) return;
    final plan = plans[_selectedPlanIndex.clamp(0, plans.length - 1)];

    setState(() => _applying = true);
    try {
      final scheduleProv = context.read<ScheduleProvider>();
      final settingsProv = context.read<SettingsProvider>();
      final appState = context.read<AppStateProvider>();

      final defaultBlocked = settingsProv.activeBlockedPackages;
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      final mobileBlocks = <ScheduleBlock>[];
      for (var i = 0; i < plan.blocks.length; i++) {
        final b = plan.blocks[i];
        final isBreak = b.category.toLowerCase().contains('break') ||
            b.taskName.toLowerCase().contains('break');
        mobileBlocks.add(ScheduleBlock(
          id: 'ai_${nowMs}_$i',
          title: b.taskName,
          category: b.category,
          startTime: DesktopSyncService.formatDesktopTimeTo12h(b.startTime24h),
          endTime: DesktopSyncService.formatDesktopTimeTo12h(b.endTime24h),
          color: isBreak
              ? 'amber'
              : (b.isLaptopStrict ? 'cyan' : 'violet'),
          blockType: isBreak ? 'break' : 'focus',
          source: 'ai',
          deviceMode: b.deviceMode,
          tasks: b.subtasks.isEmpty ? [b.taskName] : b.subtasks,
          blockedApps: isBreak ? const [] : defaultBlocked,
          allowedApps: b.allowedApps,
          mobileAllowedApps: b.isLaptopStrict ? const [] : b.mobileAllowedApps,
          allowedWebsites: b.allowedWebsites,
          allowedFiles: b.allowedFiles,
        ));
      }

      await scheduleProv.importAiBlocks(mobileBlocks, replaceToday: _replaceToday);

      // If paired with SDOES Desktop, push full desktop allowlists over LAN too!
      String desktopNote = '';
      final creds = appState.credentials;
      if (settingsProv.useDesktopCompanion && creds != null && appState.isConnected) {
        final pushRes = await DesktopSyncService.pushAiScheduleToDesktop(
          creds,
          plan.blocks.map((b) => b.toDesktopJson()).toList(),
          replaceToday: _replaceToday,
        );
        if (pushRes.ok) {
          desktopNote = ' & synced to ${appState.desktopName}';
        } else {
          desktopNote = ' on this phone. Laptop import failed. Check the connection';
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Applied "${plan.planName}" (${plan.blocks.length} blocks)$desktopNote!',
          ),
          backgroundColor: SDESColors.emerald,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final settings = context.watch<SettingsProvider>();
    final cloud = context.watch<CloudAuthProvider>();
    final masterPrompt = _buildPrompt(appState, settings, cloud);
    final mobileOnly = settings.isMobileOnly;
    final isConnected = appState.isConnected || cloud.isCloudDesktopConnected;
    final canLaunchLlm = mobileOnly || isConnected;
    final desktopLabel = appState.isConnected
        ? appState.desktopName
        : (cloud.connectedDesktop?.deviceName ?? 'SDOES Desktop');
    final desktopCount = appState.desktopInstalledApps.isNotEmpty
        ? appState.desktopInstalledApps.length
        : cloud.cloudDesktopApps.length;
    final plans = _parsed?.plans ?? const <ParsedAiPlan>[];
    final activePlan = plans.isNotEmpty
        ? plans[_selectedPlanIndex.clamp(0, plans.length - 1)]
        : null;

    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: _selectedLlm.accent,
        secondaryGlowColor: SDESColors.violet,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Generate with AI',
                            style: SDESFonts.display(size: 20, weight: FontWeight.w800),
                          ),
                          Text(
                            '5 free LLMs • zero API key • strict whitelist plans',
                            style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SDESBadge(text: 'FREE BRIDGE', color: SDESColors.cyanLight, fontSize: 8),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
                  children: [
                    // ── Device Mode / Paired Inventory Banner ─────────
                    GlassCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      borderRadius: 18,
                      borderColor: canLaunchLlm
                          ? SDESColors.emerald.withOpacity(0.5)
                          : SDESColors.amber.withOpacity(0.55),
                      child: Row(
                        children: [
                          Icon(
                            mobileOnly
                                ? Icons.smartphone_rounded
                                : (isConnected ? Icons.link_rounded : Icons.phonelink_off_rounded),
                            color: canLaunchLlm ? SDESColors.emerald : SDESColors.amber,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              mobileOnly
                                  ? 'Mobile-Only Mode • ${settings.installedApps.length} phone apps ready for LLM (no laptop required)'
                                  : (isConnected
                                      ? 'Synced with $desktopLabel • $desktopCount Desktop + ${settings.installedApps.length} Mobile apps ready for LLM'
                                      : 'Pair your Laptop first (or switch to Mobile-Only below) so the LLM knows your apps.'),
                              style: SDESFonts.body(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: canLaunchLlm ? SDESColors.emerald : SDESColors.amber,
                              ),
                            ),
                          ),
                          if (!canLaunchLlm) ...[
                            const SizedBox(width: 8),
                            SDESButton(
                              label: 'Pair',
                              isSmall: true,
                              gradient: const [SDESColors.amber, SDESColors.rose],
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ConnectionCenterScreen()),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!canLaunchLlm) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: GestureDetector(
                          onTap: () => settings.setDeviceScope(useDesktop: false, useExtension: false),
                          child: Center(
                            child: Text(
                              'Laptop not nearby? Tap to switch to Mobile-Only Mode',
                              style: SDESFonts.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: SDESColors.violet,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],

                    // ── STEP 1: Pick LLM Tab ──────────────────────────
                    Text(
                      '1. CHOOSE YOUR AI MODEL',
                      style: SDESFonts.mono(size: 10, color: SDESColors.cyanLight, letterSpacing: 1.4),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 102,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: kExternalLlmOptions.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final llm = kExternalLlmOptions[i];
                          final active = llm.id == _selectedLlm.id;
                          return SizedBox(
                            width: 128,
                            child: GlassCard(
                              padding: const EdgeInsets.all(12),
                              borderRadius: 18,
                              borderColor: active
                                  ? llm.accent.withOpacity(0.85)
                                  : SDESColors.glassRim,
                              glowColor: active ? llm.accent : null,
                              gradientColors: active
                                  ? [llm.accent.withOpacity(0.14), Colors.white]
                                  : null,
                              onTap: () => setState(() => _selectedLlm = llm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: llm.accent.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: llm.accent.withOpacity(0.5)),
                                        ),
                                        child: Text(
                                          llm.badge,
                                          style: SDESFonts.mono(
                                            size: 9,
                                            weight: FontWeight.w800,
                                            color: llm.accent,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (active)
                                        Icon(Icons.check_circle_rounded, size: 15, color: llm.accent),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    llm.name,
                                    style: SDESFonts.display(size: 15, weight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Optional quick routine chips + open button
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OPTIONAL TOPICS (OR CHAT FREELY IN ${_selectedLlm.name.toUpperCase()})',
                            style: SDESFonts.mono(size: 9, color: SDESColors.textMuted, letterSpacing: 1.1),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: kQuickGoalTopics.map((topic) {
                              final sel = _selectedTopics.contains(topic);
                              return GlassChip(
                                label: topic,
                                selected: sel,
                                accent: _selectedLlm.accent,
                                onTap: () => setState(() {
                                  if (sel) {
                                    _selectedTopics.remove(topic);
                                  } else {
                                    _selectedTopics.add(topic);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _hoursCtrl,
                            style: SDESFonts.body(size: 13),
                            decoration: const InputDecoration(
                              labelText: 'Available Hours (optional)',
                              hintText: 'e.g. 4 hrs/day: 2h morning, 2h evening',
                              prefixIcon: Icon(Icons.schedule_rounded, size: 18, color: SDESColors.textMuted),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _noteCtrl,
                            style: SDESFonts.body(size: 13),
                            decoration: const InputDecoration(
                              labelText: 'Extra Note (optional)',
                              hintText: 'e.g. Python + Core Java on laptop; lock phone',
                              prefixIcon: Icon(Icons.notes_rounded, size: 18, color: SDESColors.textMuted),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: SDESButton(
                                  label: canLaunchLlm
                                      ? 'COPY & OPEN ${_selectedLlm.name.toUpperCase()}'
                                      : 'PAIR LAPTOP FIRST TO UNLOCK',
                                  icon: canLaunchLlm ? Icons.open_in_new_rounded : Icons.link_rounded,
                                  gradient: [_selectedLlm.accent, SDESColors.cyan],
                                  onTap: canLaunchLlm
                                      ? () => _copyPromptAndOpen(_selectedLlm, appState, settings, cloud)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              GlassIconButton(
                                icon: Icons.copy_rounded,
                                size: 52,
                                iconColor: SDESColors.cyanLight,
                                tintColor: SDESColors.cyan,
                                onTap: canLaunchLlm
                                    ? () async {
                                        await Clipboard.setData(ClipboardData(text: masterPrompt));
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('SDOES prompt copied to clipboard!')),
                                        );
                                      }
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Prompt is copied — never auto-sent. Paste in ${_selectedLlm.name}, chat your routine to get 2–3 plan choices, then copy the Step 3 JSON block below.',
                            style: SDESFonts.body(size: 11, color: SDESColors.textMuted, height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => setState(() => _showPromptPreview = !_showPromptPreview),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showPromptPreview
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: SDESColors.cyanLight,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _showPromptPreview ? 'Hide prompt preview' : 'Preview SDOES prompt',
                                  style: SDESFonts.body(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: SDESColors.cyanLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_showPromptPreview) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SDESColors.cardBorder),
                              ),
                              child: Text(
                                masterPrompt,
                                style: SDESFonts.mono(size: 9.5, color: SDESColors.textSecondary, height: 1.4),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── STEP 2: Paste AI Plan ─────────────────────────
                    Row(
                      children: [
                        Text(
                          '2. PASTE AI SCHEDULE',
                          style: SDESFonts.mono(size: 10, color: SDESColors.violetLight, letterSpacing: 1.4),
                        ),
                        const Spacer(),
                        GlassChip(
                          label: 'Paste Clipboard',
                          icon: Icons.content_paste_rounded,
                          selected: true,
                          accent: SDESColors.violetLight,
                          onTap: _pasteFromClipboard,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _pasteCtrl,
                            onChanged: _onPasteChanged,
                            maxLines: 5,
                            style: SDESFonts.mono(size: 11, color: SDESColors.textPrimary),
                            decoration: const InputDecoration(
                              hintText: 'Paste the LLM response or SDES_SCHEDULE_V1 JSON here…',
                            ),
                          ),
                          if (_parsed?.error != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: SDESColors.crimson.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SDESColors.crimson.withOpacity(0.4)),
                              ),
                              child: Text(
                                _parsed!.error!,
                                style: SDESFonts.body(size: 11, color: const Color(0xFFFCA5A5)),
                              ),
                            ),
                          ],
                          if (plans.length > 1) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(plans.length, (i) {
                                return GlassChip(
                                  label: '${plans[i].planName} (${plans[i].blocks.length})',
                                  selected: _selectedPlanIndex == i,
                                  accent: SDESColors.cyanLight,
                                  onTap: () => setState(() => _selectedPlanIndex = i),
                                );
                              }),
                            ),
                          ],
                          if (activePlan != null) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: SDESColors.emerald, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${activePlan.planName} • ${activePlan.blocks.length} blocks',
                                    style: SDESFonts.body(
                                      size: 13,
                                      weight: FontWeight.w700,
                                      color: SDESColors.emerald,
                                    ),
                                  ),
                                ),
                                Text('Replace today', style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                                SDESToggle(
                                  value: _replaceToday,
                                  onChanged: (v) => setState(() => _replaceToday = v),
                                  activeColor: SDESColors.emerald,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...activePlan.blocks.map(_buildPreviewTile),
                            const SizedBox(height: 14),
                            SDESButton(
                              label: _applying ? 'APPLYING...' : 'APPLY & ENFORCE SCHEDULE',
                              icon: Icons.shield_rounded,
                              onTap: _applying ? null : _applySelectedPlan,
                            ),
                          ],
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
  }

  Widget _buildPreviewTile(ParsedAiBlock b) {
    final start12 = DesktopSyncService.formatDesktopTimeTo12h(b.startTime24h);
    final end12 = DesktopSyncService.formatDesktopTimeTo12h(b.endTime24h);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: b.isLaptopStrict
              ? SDESColors.crimson.withOpacity(0.35)
              : Colors.white.withOpacity(0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(b.taskName, style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
              ),
              Text(
                '$start12 – $end12',
                style: SDESFonts.mono(size: 10, color: SDESColors.cyanLight, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              SDESBadge(
                text: b.isLaptopStrict ? 'LAPTOP ONLY • PHONE LOCKED' : b.deviceMode.toUpperCase(),
                color: b.isLaptopStrict ? SDESColors.crimson : SDESColors.emerald,
                fontSize: 8,
              ),
              ...b.allowedApps.take(3).map(
                    (a) => SDESBadge(text: a, color: SDESColors.violetLight, fontSize: 8),
                  ),
              ...b.allowedWebsites.take(3).map(
                    (w) => SDESBadge(text: w, color: SDESColors.cyanLight, fontSize: 8),
                  ),
              ...b.allowedFiles.take(2).map(
                    (f) => SDESBadge(text: f, color: SDESColors.amber, fontSize: 8),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
