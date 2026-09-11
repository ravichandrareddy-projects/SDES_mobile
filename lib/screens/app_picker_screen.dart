import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

/// Screen that lists all installed user apps so the user can pick
/// which ones to block during a focus session.
class AppPickerScreen extends StatefulWidget {
  final List<String> initialSelected; // package names already selected

  const AppPickerScreen({super.key, this.initialSelected = const []});

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  List<AppInfo> _apps = [];
  List<AppInfo> _filtered = [];
  final Set<String> _selected = {};
  bool _loading = true;
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.initialSelected);
    _loadApps();
    _search.addListener(_onSearch);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      // excludeSystemApps = true, withIcon = true
      final apps = await InstalledApps.getInstalledApps(true, true);
      // Sort alphabetically by app name
      apps.sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
      if (mounted) {
        setState(() {
          _apps = apps;
          _filtered = apps;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch() {
    final q = _search.text.toLowerCase();
    setState(() {
      _filtered = _apps
          .where((a) => (a.name ?? '').toLowerCase().contains(q))
          .toList();
    });
  }

  void _toggle(String packageName) {
    setState(() {
      if (_selected.contains(packageName)) {
        _selected.remove(packageName);
      } else {
        _selected.add(packageName);
      }
    });
  }

  void _done() => Navigator.pop(context, _selected.toList());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: SDESColors.crimson,
        secondaryGlowColor: SDESColors.violet,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context, null),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: SDESColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SDESColors.borderSlate),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: SDESColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Block Apps',
                            style: TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: SDESColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${_selected.length} selected',
                            style: const TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 10,
                              color: SDESColors.crimson,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Done button
                    GestureDetector(
                      onTap: _done,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [SDESColors.crimson, SDESColors.violet],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: SDESColors.crimson.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_rounded,
                                size: 14, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(
                              'DONE (${_selected.length})',
                              style: const TextStyle(
                                fontFamily: 'JetBrainsMono',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Search bar ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TextField(
                  controller: _search,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      color: SDESColors.textPrimary,
                      fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search apps...',
                    hintStyle: const TextStyle(
                        color: SDESColors.textMuted, fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: SDESColors.textMuted, size: 20),
                    suffixIcon: _search.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () => _search.clear(),
                            child: const Icon(Icons.close_rounded,
                                color: SDESColors.textMuted, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: SDESColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: SDESColors.borderSlate),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: SDESColors.borderSlate),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: SDESColors.crimson, width: 1.5),
                    ),
                  ),
                ),
              ),

              // ── Stats bar ─────────────────────────────────────────────
              if (!_loading)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        '${_filtered.length} apps on your device',
                        style: const TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 10,
                          color: SDESColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      if (_selected.isNotEmpty)
                        GestureDetector(
                          onTap: () => setState(() => _selected.clear()),
                          child: const Text(
                            'Clear All',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: SDESColors.crimson,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

              // ── App list ──────────────────────────────────────────────
              Expanded(
                child: _loading
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                                color: SDESColors.violet),
                            SizedBox(height: 16),
                            Text(
                              'Scanning your apps...',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                color: SDESColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'No apps found',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  color: SDESColors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            padding:
                                const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: _filtered.length,
                            itemBuilder: (context, i) {
                              final app = _filtered[i];
                              final pkg = app.packageName ?? '';
                              final name = app.name ?? pkg;
                              final isSelected = _selected.contains(pkg);
                              final icon = app.icon; // Uint8List?

                              return GestureDetector(
                                onTap: () => _toggle(pkg),
                                child: AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 150),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? SDESColors.crimson
                                            .withOpacity(0.1)
                                        : SDESColors.surface,
                                    borderRadius:
                                        BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? SDESColors.crimson
                                              .withOpacity(0.5)
                                          : SDESColors.borderSlate,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // App icon
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                        child: icon != null
                                            ? Image.memory(
                                                icon,
                                                width: 40,
                                                height: 40,
                                                gaplessPlayback: true,
                                              )
                                            : Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  color: SDESColors
                                                      .borderSlate,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8),
                                                ),
                                                child: const Icon(
                                                    Icons.android_rounded,
                                                    size: 24,
                                                    color: SDESColors
                                                        .textMuted),
                                              ),
                                      ),
                                      const SizedBox(width: 14),
                                      // Name + package
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 14,
                                                fontWeight:
                                                    FontWeight.w600,
                                                color: isSelected
                                                    ? SDESColors.crimson
                                                    : SDESColors
                                                        .textPrimary,
                                              ),
                                            ),
                                            Text(
                                              pkg,
                                              style: const TextStyle(
                                                fontFamily: 'JetBrainsMono',
                                                fontSize: 9,
                                                color: SDESColors.textMuted,
                                              ),
                                              maxLines: 1,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      // Checkbox
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 150),
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? SDESColors.crimson
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: isSelected
                                                ? SDESColors.crimson
                                                : SDESColors.borderSlate,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: isSelected
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 14,
                                                color: Colors.white)
                                            : null,
                                      ),
                                    ],
                                  ),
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
  }
}
