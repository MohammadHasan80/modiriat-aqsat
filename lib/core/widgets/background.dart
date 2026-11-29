import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Luxury background: matte obsidian → warm charcoal gradient with ambient
/// radial glows (warm champagne gold at the top behind the summary cards,
/// faint copper at the bottom). Pure RadialGradients — zero GPU blur.
///
/// v1.5.0: fully palette-driven — dark (default) uses the champagne-gold
/// obsidian look, light uses warm cream + orange glows. The status-bar icon
/// brightness follows the active theme via [AnnotatedRegion].
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLight = AppColors.isLight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isLight
          ? SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: AppColors.bgBottom,
            )
          : SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: AppColors.bgBottom,
            ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bgBottom],
          ),
        ),
        child: Stack(
          children: [
            // Warm gold / orange glow behind the top summary card.
            _Orb(
              color: AppColors.gold,
              size: 420,
              alignment: const Alignment(0.0, -1.08),
              opacity: isLight ? 0.14 : 0.16,
            ),
            // Soft gold from the left edge.
            _Orb(
              color: AppColors.goldDim,
              size: 300,
              alignment: const Alignment(-1.25, -0.30),
              opacity: isLight ? 0.10 : 0.09,
            ),
            // Faint copper from the bottom-right.
            _Orb(
              color: AppColors.copper,
              size: 340,
              alignment: const Alignment(1.30, 1.12),
              opacity: isLight ? 0.08 : 0.10,
            ),
            Positioned.fill(child: child),
          ],
        ),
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
