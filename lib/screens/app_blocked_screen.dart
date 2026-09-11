import 'package:flutter/material.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

class AppBlockedScreen extends StatelessWidget {
  const AppBlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: SDESColors.crimson,
        secondaryGlowColor: SDESColors.crimson.withOpacity(0.5),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    color: SDESColors.crimson.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: SDESColors.crimson.withOpacity(0.5), width: 2),
                    boxShadow: [BoxShadow(color: SDESColors.crimson.withOpacity(0.3), blurRadius: 40)],
                  ),
                  child: const Icon(Icons.block_rounded, size: 60, color: SDESColors.crimson),
                ),
                const SizedBox(height: 32),
                const Text('ACCESS DENIED', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 32, fontWeight: FontWeight.w900, color: SDESColors.crimson, letterSpacing: 2)),
                const SizedBox(height: 16),
                const Text('This app is blocked during FOCUS MODE.\nStay disciplined.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 16, color: SDESColors.textPrimary)),
                const SizedBox(height: 48),
                SDESButton(
                  label: 'I Understand',
                  gradient: const [SDESColors.violet, SDESColors.violetDark],
                  onTap: () => Navigator.pop(context),
                ),
                const Spacer(),
                const Text('Emergency Override (-10 pts)', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted, decoration: TextDecoration.underline)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
