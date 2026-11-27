import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Deep midnight navy → charcoal gradient with subtle ambient glowing orbs
/// behind the glass UI (cyan top, warm orange bottom).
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
          const _Orb(
            color: AppColors.cyan,
            size: 340,
            alignment: Alignment(-1.15, -1.2),
            opacity: 0.17,
          ),
          const _Orb(
            color: AppColors.orange,
            size: 320,
            alignment: Alignment(1.25, 1.15),
            opacity: 0.14,
          ),
          const _Orb(
            color: AppColors.cyanDim,
            size: 260,
            alignment: Alignment(1.3, -0.4),
            opacity: 0.10,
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
