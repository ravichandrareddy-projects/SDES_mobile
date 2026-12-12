import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

class AppPickerScreen extends StatefulWidget {
  final List<String> initialSelected;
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
      final apps = await InstalledApps.getInstalledApps(true, true);
      apps.sort((a, b) => (a.name).compareTo(b.name));
      if (mounted) {
        setState(() {
          _apps = apps;
          _filtered = apps;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch() {
    final q = _search.text.toLowerCase();
    setState(() {
      _filtered = _apps
          .where((a) =>
              a.name.toLowerCase().contains(q) || a.packageName.toLowerCase().contains(q))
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.pop(context, null),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pick Apps to Block',
                              style: SDESFonts.display(size: 19, weight: FontWeight.w800)),
                          Text('${_selected.length} selected',
                              style: SDESFonts.mono(size: 10, color: SDESColors.crimson)),
                        ],
                      ),
                    ),
                    SDESButton(
                      label: 'DONE (${_selected.length})',
                      icon: Icons.check_rounded,
                      isSmall: true,
                      gradient: const [SDESColors.crimson, SDESColors.violet],
                      onTap: () => Navigator.pop(context, _selected.toList()),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TextField(
                  controller: _search,
                  style: SDESFonts.body(size: 14),
                  decoration: InputDecoration(
                    hintText: 'Search installed apps…',
                    prefixIcon: const Icon(Icons.search_rounded, color: SDESColors.textMuted, size: 20),
                    suffixIcon: _search.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () => _search.clear(),
                            child: const Icon(Icons.close_rounded, color: SDESColors.textMuted, size: 18),
                          )
                        : null,
                  ),
                ),
              ),
              if (!_loading)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Row(
                    children: [
                      Text('${_filtered.length} apps installed',
                          style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                      const Spacer(),
                      if (_selected.isNotEmpty)
                        GestureDetector(
                          onTap: () => setState(() => _selected.clear()),
                          child: Text(
                            'Clear All',
                            style: SDESFonts.body(
                                size: 12, color: SDESColors.crimson, weight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: _loading
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(color: SDESColors.cyanLight),
                            const SizedBox(height: 14),
                            Text('Scanning installed apps…',
                                style: SDESFonts.body(size: 13, color: SDESColors.textMuted)),
                          ],
                        ),
                      )
                    : _filtered.isEmpty
                        ? Center(
                            child: Text('No matching apps found',
                                style: SDESFonts.body(size: 14, color: SDESColors.textMuted)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: _filtered.length,
                            itemBuilder: (context, i) {
                              final app = _filtered[i];
                              final pkg = app.packageName;
                              final name = app.name;
                              final isSelected = _selected.contains(pkg);
                              final icon = app.icon;

                              return GlassCard(
                                margin: const EdgeInsets.only(bottom: 9),
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                                borderRadius: 17,
                                borderColor: isSelected
                                    ? SDESColors.crimson.withOpacity(0.55)
                                    : SDESColors.glassRim,
                                onTap: () => _toggle(pkg),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: icon != null
                                          ? Image.memory(icon, width: 40, height: 40, gaplessPlayback: true)
                                          : Container(
                                              width: 40,
                                              height: 40,
                                              color: Colors.white.withOpacity(0.08),
                                              child: const Icon(Icons.android_rounded,
                                                  size: 22, color: SDESColors.textMuted),
                                            ),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: SDESFonts.body(
                                              size: 14,
                                              weight: FontWeight.w700,
                                              color: isSelected
                                                  ? SDESColors.crimson
                                                  : SDESColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            pkg,
                                            style: SDESFonts.mono(size: 9, color: SDESColors.textMuted),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: isSelected ? SDESColors.crimson : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isSelected
                                              ? SDESColors.crimson
                                              : Colors.white.withOpacity(0.22),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                                          : null,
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
  }
}
