import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../theme/sdes_theme.dart';

class AppPickerScreen extends StatefulWidget {
  final List<String> initialSelected;
  const AppPickerScreen({super.key, this.initialSelected = const []});

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  late final Set<String> selected = widget.initialSelected.toSet();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Apps to block'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, selected.toList()),
            child: const Text('Done'),
          ),
        ],
      ),
      body: SafeArea(
          child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              child: AppChoices(
                selected: (app) => selected.contains(app.packageName),
                onChange: (packages, value) => setState(() {
                  if (value) {
                    selected.addAll(packages);
                  } else {
                    selected.removeAll(packages);
                  }
                }),
              ))),
    );
  }
}

class AppChoices extends StatefulWidget {
  const AppChoices({super.key, required this.selected, required this.onChange, this.showAlways = false});
  final bool Function(BlockedApp) selected;
  final void Function(Iterable<String>, bool) onChange;
  final bool showAlways;

  @override
  State<AppChoices> createState() => _AppChoicesState();
}

class _AppChoicesState extends State<AppChoices> {
  final _search = TextEditingController();
  bool _selectedOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SettingsProvider>().scanInstalledAppsInBackground();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final query = _search.text.trim().toLowerCase();
    final apps = settings.installedApps;
    final chosen = apps.where(widget.selected).length;
    final filtered = apps
        .where((app) =>
            (!_selectedOnly || widget.selected(app)) &&
            (app.name.toLowerCase().contains(query) || app.packageName.toLowerCase().contains(query)))
        .toList();
    final visible = filtered.map((app) => app.packageName).toList();
    final all = filtered.isNotEmpty && filtered.every(widget.selected);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search apps or packages',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_search.clear),
                  ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(children: [
          Expanded(
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilterChip(
                    side: BorderSide.none,
                    backgroundColor: SDESColors.bgDeep,
                    selectedColor: const Color(0xFFE6DBFF),
                    shape: const StadiumBorder(),
                    label: Text('$chosen selected', overflow: TextOverflow.ellipsis),
                    selected: _selectedOnly,
                    onSelected: (value) => setState(() => _selectedOnly = value),
                  ))),
          TextButton(
            onPressed: visible.isEmpty ? null : () => widget.onChange(visible, !all),
            child: Text(all
                ? (query.isEmpty ? 'Clear all' : 'Clear results')
                : (query.isEmpty ? 'Select all' : 'Select results')),
          ),
        ]),
      ),
      Expanded(
          child: settings.scanningApps
              ? const Center(child: CircularProgressIndicator())
              : settings.scanError != null
                  ? Center(
                      child: TextButton.icon(
                          icon: const Icon(Icons.refresh),
                          onPressed: () => settings.scanInstalledAppsInBackground(force: true),
                          label: Text(settings.scanError!)))
                  : filtered.isEmpty
                      ? const Center(child: Text('No matching apps'))
                      : ListView.separated(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: filtered.length,
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                          separatorBuilder: (_, __) => const Divider(indent: 64, height: 1),
                          itemBuilder: (context, index) {
                            final app = filtered[index];
                            final checked = widget.selected(app);
                            void toggle() => widget.onChange([app.packageName], !checked);
                            return ListTile(
                              key: ValueKey(app.packageName),
                              onTap: toggle,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              leading: app.icon == null
                                  ? CircleAvatar(
                                      backgroundColor: SDESColors.bgDeep,
                                      foregroundColor: SDESColors.violet,
                                      child: Text(
                                          app.name.isEmpty ? '?' : app.name.characters.first.toUpperCase(),
                                          style: SDESFonts.display(size: 16, color: SDESColors.violet)))
                                  : Image.memory(app.icon!, width: 38, height: 38),
                              title: Text(app.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SDESFonts.body(size: 15, weight: FontWeight.w700)),
                              subtitle: app.blockAlways
                                  ? Text('Always blocked',
                                      style: SDESFonts.body(size: 12, color: SDESColors.crimson))
                                  : null,
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                Checkbox(
                                    value: checked,
                                    activeColor: SDESColors.violet,
                                    semanticLabel: 'Block ${app.name} during focus',
                                    onChanged: (_) => toggle()),
                                if (widget.showAlways)
                                  IconButton(
                                    tooltip: app.blockAlways ? 'Remove always block' : 'Always block',
                                    icon: Icon(app.blockAlways ? Icons.lock : Icons.lock_open_outlined,
                                        color: app.blockAlways ? SDESColors.crimson : SDESColors.textMuted),
                                    onPressed: () => settings.toggleAlwaysBlock(app.packageName),
                                  ),
                              ]),
                            );
                          },
                        )),
    ]);
  }
}
