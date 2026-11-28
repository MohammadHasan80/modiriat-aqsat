import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Deep matte obsidian black gradient with a subtle warm golden ambient
/// radial glow behind the top summary cards and a faint copper orb at the
/// bottom — luxury champagne-gold ambience, painted once (no blur).
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, AppColors.bgBottom],
        ),
      ),
      child: Stack(
        children: [
          // Warm golden ambient glow behind the top summary cards.
          const _Orb(
            color: AppColors.gold,
            size: 420,
            alignment: Alignment(0.0, -1.05),
            opacity: 0.13,
          ),
          const _Orb(
            color: AppColors.goldBright,
            size: 280,
            alignment: Alignment(-1.2, -0.85),
            opacity: 0.08,
          ),
          // Faint copper warmth near the bottom action area.
          const _Orb(
            color: AppColors.copper,
            size: 340,
            alignment: Alignment(1.25, 1.15),
            opacity: 0.10,
          ),
          const _Orb(
            color: AppColors.goldDim,
            size: 260,
            alignment: Alignment(1.3, -0.4),
            opacity: 0.07,
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({
    required this.color,
    required this.size,
    required this.alignment,
    required this.opacity,
  });

  final Color color;
  final double size;
  final AlignmentGeometry alignment;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withOpacity(opacity),
                color.withOpacity(0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
