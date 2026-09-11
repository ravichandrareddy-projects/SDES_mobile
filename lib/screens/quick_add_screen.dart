import 'package:flutter/material.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key});

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  String _category = 'Dev';
  int _priority = 3;
  String _level = 'Normal';
  final _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: const Text('Quick Add'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextField(
                    controller: _ctrl,
                    maxLines: 3,
                    style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 24, color: SDESColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'What will you execute next?',
                      hintStyle: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 24, color: SDESColors.textMuted.withOpacity(0.5)),
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      filled: false,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('CATEGORY', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: ['Dev', 'Work', 'Health', 'Personal', 'Break'].map((c) => _Chip(
                      label: c,
                      isSelected: _category == c,
                      onTap: () => setState(() => _category = c),
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                  const Text('ENFORCEMENT', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: ['Soft', 'Normal', 'Strict'].map((l) => _Chip(
                      label: l,
                      isSelected: _level == l,
                      onTap: () => setState(() => _level = l),
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                  const Text('PRIORITY', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted)),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(5, (i) => IconButton(
                      icon: Icon(i < _priority ? Icons.star_rounded : Icons.star_border_rounded, color: SDESColors.amber),
                      onPressed: () => setState(() => _priority = i + 1),
                    )),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SDESButton(
                label: 'Save Task',
                icon: Icons.check_rounded,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? SDESColors.cyan.withOpacity(0.2) : SDESColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? SDESColors.cyan : SDESColors.borderSlate),
        ),
        child: Text(label, style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: isSelected ? SDESColors.cyan : SDESColors.textSecondary)),
      ),
    );
  }
}
