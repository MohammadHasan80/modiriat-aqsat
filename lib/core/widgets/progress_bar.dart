import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Glowing progress bar: champagne gold (paid) over frosted track.
/// Turns warm copper when the loan has an urgent/overdue next installment.
class GlassProgressBar extends StatelessWidget {
  const GlassProgressBar({
    super.key,
    required this.value,
    this.height = 10,
    this.accent,
  });

  final double value; // 0..1
  final double height;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent ?? AppColors.gold;
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        // Track: faint white on dark, faint black on light — keeps the
        // frosted track visible in both themes.
        color: AppColors.isLight
            ? Colors.black.withOpacity(0.06)
            : Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: AppColors.glassBorder, width: 1),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: clamped,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: LinearGradient(
                      colors: [
                        Color.lerp(accent, Colors.white, 0.25)!,
                        accent,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.55),
                        blurRadius: 12,
                        offset: const Offset(0, 0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
