import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted-glass panel: BackdropFilter blur 20, rgba(255,255,255,0.06) fill,
/// 1px rgba(255,255,255,0.12) inner border, iOS-style 24px rounded corners,
/// optional accent glow behind the panel.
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

    Widget panel = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: kGlassBlur, sigmaY: kGlassBlur),
        child: Container(
          width: width,
          height: height,
          alignment: alignment,
          padding: padding,
          decoration: BoxDecoration(
            color: fill ?? AppColors.glassFill,
            borderRadius: radius,
            border:
                Border.all(color: border ?? AppColors.glassBorder, width: 1),
          ),
          child: child,
        ),
      ),
    );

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
      child: Icon(icon, size: iconSize, color: iconColor ?? AppColors.textSecondary),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
