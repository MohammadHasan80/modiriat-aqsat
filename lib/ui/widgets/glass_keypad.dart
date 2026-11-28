import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// iOS-style frosted numeric keypad used by the app-lock screen and the PIN
/// sheets. Persian digits with tabular numerals; callbacks are optional so
/// the sheet can render it read-only while submitting.
class GlassKeypad extends StatelessWidget {
  const GlassKeypad({
    super.key,
    this.onDigit,
    this.onBackspace,
    this.accent = AppColors.gold,
  });

  final ValueChanged<String>? onDigit;
  final VoidCallback? onBackspace;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    // LTR keypad: ۱ ۲ ۳ starts at the LEFT (standard phone layout) even
    // though the app shell is RTL; backspace lands bottom-right.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          _row(const [('۱', '1'), ('۲', '2'), ('۳', '3')]),
          const SizedBox(height: 10),
          _row(const [('۴', '4'), ('۵', '5'), ('۶', '6')]),
          const SizedBox(height: 10),
          _row(const [('۷', '7'), ('۸', '8'), ('۹', '9')]),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(width: 66, height: 56),
              const SizedBox(width: 14),
              _Key(
                label: '۰',
                accent: accent,
                onTap: onDigit == null ? null : () => onDigit!('0'),
              ),
              const SizedBox(width: 14),
              _Key(
                icon: Icons.backspace_outlined,
                accent: accent,
                onTap: onBackspace,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(List<(String, String)> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          _Key(
            label: keys[i].$1,
            accent: accent,
            onTap: onDigit == null ? null : () => onDigit!(keys[i].$2),
          ),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    this.label,
    this.icon,
    required this.accent,
    this.onTap,
  });

  final String? label;
  final IconData? icon;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isAccent = icon != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 66,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: isAccent ? accent.withOpacity(0.08) : AppColors.glassFill,
          border: Border.all(
            color: isAccent ? accent.withOpacity(0.30) : AppColors.glassBorder,
          ),
        ),
        child: icon != null
            ? Icon(icon, size: 22, color: accent)
            : Text(
                label!,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
      ),
    );
  }
}
