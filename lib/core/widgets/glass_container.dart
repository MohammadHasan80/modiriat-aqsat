import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Luxury light card panel — GPU-friendly.
///
/// Performance note: the old implementation wrapped EVERY card in a
/// BackdropFilter; stacked blurs on scrollable list items caused severe GPU
/// frame drops on Android. The clean white-card look is rendered with a
/// lightweight solid white BoxDecoration framed by a crisp 1px light-gray
/// hairline border and a soft ambient shadow, and each panel is wrapped in a
/// [RepaintBoundary] so scrolling and animations stay locked at 60/120fps.
///
/// The real [BackdropFilter] is now reserved strictly for modal bottom
/// sheets — opt in per-instance with [blur] (never use inside lists).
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
    this.blur = false,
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

  /// Real backdrop blur — ONLY for modal bottom sheets shown outside
  /// scrollables. Leave false (default) everywhere else.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final radius = radiusGeometry ?? BorderRadius.circular(borderRadius);
    final geometry = radiusGeometry;
    final BorderRadius inkRadius = geometry is BorderRadius
        ? geometry
        : BorderRadius.circular(borderRadius);

    Widget panel = Container(
      width: width,
      height: height,
      alignment: alignment,
      padding: padding,
      decoration: BoxDecoration(
        // Clean solid white card on the off-white background.
        color: fill ?? AppColors.glassFill,
        borderRadius: radius,
        border:
            Border.all(color: border ?? AppColors.glassBorder, width: 1),
        boxShadow: [
          // Soft ambient shadow — cheap, painted once per card.
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (blur) {
      panel = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: kGlassBlur, sigmaY: kGlassBlur),
          child: panel,
        ),
      );
    }

    if (glowColor != null) {
      // Accent glow — capped so it stays subtle on the light background.
      final capped = glowOpacity.clamp(0.0, 0.20).toDouble();
      panel = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: glowColor!.withOpacity(capped),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: panel,
      );
    }

    // Repaint each card into its own layer — scrolling never re-paints
    // neighbouring cards, keeping the list at 60/120fps.
    panel = RepaintBoundary(child: panel);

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

/// Small deep-orange glass circular icon button (headers, nav, close).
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
      child: Icon(icon,
          size: iconSize, color: iconColor ?? AppColors.textSecondary),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
