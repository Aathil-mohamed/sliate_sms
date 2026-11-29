import 'package:flutter/material.dart';

/// Dynamic Ambient Aurora / Mesh Gradient Background with floating refraction orbs
class AuroraBackground extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final Color? orb1Color;
  final Color? orb2Color;

  const AuroraBackground({
    super.key,
    required this.child,
    this.colors,
    this.orb1Color,
    this.orb2Color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final defaultColors = isDark
        ? const [Color(0xFF0F0C29), Color(0xFF1B1464), Color(0xFF242B48)]
        : const [Color(0xFFE8EEF8), Color(0xFFF2F5FB), Color(0xFFE2EAF8)];

    final primaryOrb = orb1Color ?? theme.colorScheme.secondary.withValues(alpha: 0.28);
    final secondaryOrb = orb2Color ?? theme.colorScheme.primary.withValues(alpha: 0.35);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? defaultColors,
        ),
      ),
      child: Stack(
        children: [
          // Ambient Glow Orb 1 (Top Left)
          Positioned(
            top: -60,
            left: -40,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryOrb,
              ),
            ),
          ),
          // Ambient Glow Orb 2 (Bottom Right)
          Positioned(
            bottom: 100,
            right: -60,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secondaryOrb,
              ),
            ),
          ),
          // Ambient Glow Orb 3 (Center subtle accent)
          Positioned(
            top: 280,
            right: 40,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryOrb.withValues(alpha: 0.15),
              ),
            ),
          ),
          // Body Content
          SafeArea(child: child),
        ],
      ),
    );
  }
}
