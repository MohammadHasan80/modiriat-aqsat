import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Luxury panel — frosted-glass look WITHOUT BackdropFilter.
///
/// Performance: BackdropFilter forces a full-screen saveLayer + Gaussian
/// blur on every frame and is the #1 cause of dropped frames in scrolling
/// lists (60→30fps). The same depth is faked here with a cheap vertical
/// gradient fill (white 4% → 2%), a 1px champagne-gold border and a subtle
/// top-edge specular highlight, all of which rasterize once and stay at
/// 60–120fps. The panel is wrapped in [RepaintBoundary] so its painting is
/// cached and never re-rasterized while sibling list items scroll.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = kGlassRadius,
    this.radiusGeometry,
    this.padding,
    this.margin,
    this.fill,
    this.border,
    this.glowColor,
    this.glowOpacity = 0.28,
    this.onTap,
    this.width,
    this.height,
    this.alignment,
  });

  final Widget child;
  final double borderRadius;

  /// Optional full geometry (e.g. only top corners for bottom sheets).
  final BorderRadiusGeometry? radiusGeometry;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? fill;
  final Color? border;
  final Color? glowColor;
  final double glowOpacity;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;

  @override
  Widget build(BuildContext context) {
    final radius = radiusGeometry ?? BorderRadius.circular(borderRadius);
    final geometry = radiusGeometry;
    final BorderRadius inkRadius = geometry is BorderRadius
        ? geometry
        : BorderRadius.circular(borderRadius);

    // -----------------------------------------------------------------
    // IMPORTANT — alpha preservation (fixes v1.7.0 regression where dark
    // mode cards rendered cream/light):
    // `withOpacity()` REPLACES a color's alpha instead of scaling it. The
    // dark palette's glass tokens are already translucent (glassFillStrong
    // = 8% white, glassFill = 4% white) and custom `fill:` arguments arrive
    // pre-scaled (e.g. accent.withOpacity(0.10)). Re-applying withOpacity
    // therefore blew the intended 4–10% up to 95% — opaque white cards on
    // the obsidian background. We now use the token's OWN alpha for the
    // top edge and fade it toward the bottom (55%) with `withAlpha()`,
    // which keeps every palette — dark and light — pixel-correct.
    // -----------------------------------------------------------------
    final Color? customFill = fill; // local — enables Dart null promotion
    final Color topFill = customFill ?? AppColors.glassFillStrong;
    final Color bottomFill = customFill == null
        ? AppColors.glassFill
        // Fully-opaque fills (bottom sheets / solid panels) must NOT fade —
        // a 55% bottom edge would let the page behind bleed through.
        : (customFill.alpha == 0xFF
            ? customFill
            // Translucent tint fills: fade 55% toward the bottom edge,
            // preserving the caller's alpha.
            : customFill.withAlpha((customFill.alpha * 0.55).round()));

    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        // Frosted depth simulated by a vertical gradient — no GPU blur.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topFill, bottomFill],
        ),
        borderRadius: radius,
        border: Border.all(color: border ?? AppColors.glassBorder, width: 1),
      ),
      child: Container(
        width: width,
        height: height,
        alignment: alignment,
        padding: padding,
        child: child,
      ),
    );

    // Top-edge specular highlight (mirror line) — one thin gradient strip.
    panel = Stack(
      children: [
        panel,
        Positioned(
          top: 1,
          left: 10,
          right: 10,
          child: IgnorePointer(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.0),
                    Colors.white.withOpacity(0.14),
                    Colors.white.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    panel = RepaintBoundary(child: panel);

    if (glowColor != null) {
      panel = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: glowColor!.withOpacity(glowOpacity),
              blurRadius: 26,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: panel,
      );
    }

    if (onTap != null) {
      panel = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: inkRadius,
          onTap: onTap,
          child: panel,
        ),
      );
    }

    if (margin != null) {
      panel = Padding(padding: margin!, child: panel);
    }

    return panel;
  }
}

/// Small frosted circular icon button (used for headers, nav, close buttons).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 42,
    this.iconSize = 20,
    this.iconColor,
    this.glowColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final Color? glowColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = GlassContainer(
      borderRadius: size / 2,
      width: size,
      height: size,
      glowColor: glowColor,
      glowOpacity: 0.35,
      onTap: onTap,
      child: Icon(icon, size: iconSize, color: iconColor ?? AppColors.iconIvory),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
