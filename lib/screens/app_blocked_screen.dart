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
        secondaryGlowColor: SDESColors.violet,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                padding: const EdgeInsets.all(28),
                borderRadius: 28,
                borderColor: SDESColors.crimson.withOpacity(0.5),
                glowColor: SDESColors.crimson,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            SDESColors.crimson.withOpacity(0.32),
                            SDESColors.rose.withOpacity(0.14),
                          ],
                        ),
                        border: Border.all(color: SDESColors.crimson.withOpacity(0.65), width: 2),
                        boxShadow: [
                          BoxShadow(color: SDESColors.crimson.withOpacity(0.35), blurRadius: 30),
                        ],
                      ),
                      child: const Icon(Icons.shield_rounded, size: 48, color: SDESColors.crimson),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'SHIELD ACTIVE',
                      style: SDESFonts.display(
                        size: 26,
                        weight: FontWeight.w900,
                        color: SDESColors.crimson,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'This app is locked during your active SDES Focus session. Return to your mission.',
                      textAlign: TextAlign.center,
                      style: SDESFonts.body(size: 14, color: SDESColors.textSecondary, height: 1.45),
                    ),
                    const SizedBox(height: 28),
                    SDESButton(
                      label: 'BACK TO FOCUS',
                      icon: Icons.arrow_back_rounded,
                      gradient: const [SDESColors.violet, SDESColors.cyan],
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
