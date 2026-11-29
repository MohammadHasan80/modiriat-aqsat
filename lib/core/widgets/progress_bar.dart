import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Glowing progress bar: luminous deep-orange ramp over a faint gray track.
/// Turns warm amber when the loan has an urgent/overdue next installment.
class GlassProgressBar extends StatelessWidget {
  const GlassProgressBar({
    super.key,
    required this.value,
    this.height = 10,
    this.accent = AppColors.gold,
  });

  final double value; // 0..1
  final double height;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.textFaint.withOpacity(0.14),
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
                      // Soft orange ramp: #FFD180 → accent → #E64A19.
                      colors: [
                        Color.lerp(accent, AppColors.goldSoft, 0.55)!,
                        accent,
                        Color.lerp(accent, AppColors.goldDim, 0.55)!,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.35),
                        blurRadius: 10,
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
