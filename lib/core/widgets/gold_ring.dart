import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Luminous circular progress ring for the hero debt-summary card.
/// Emerald sweep gradient (#BBF7D0 → #4ADE80 → #15803D) with a soft
/// glow, over a faint frosted track. Wrapped in [RepaintBoundary]; the
/// painter is cheap (two arcs) and repaints only when [value] changes.
class GoldProgressRing extends StatelessWidget {
  const GoldProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.stroke = 7,
  });

  final double value; // 0..1
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value: clamped, stroke: stroke),
          child: Center(
            child: Text(
              '${toFaNum((clamped * 100).round())}٪',
              style: TextStyle(
                fontSize: size >= 56 ? 13 : 11,
                fontWeight: FontWeight.w800,
                color: AppColors.goldBright,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.stroke});

  final double value;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - stroke / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Frosted track
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withOpacity(0.08);
    canvas.drawCircle(center, radius, track);

    // Soft warm glow behind the arc
    if (value > 0) {
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 2 * math.pi,
          colors: [Color(0x55BBF7D0), Color(0x444ADE80), Color(0x3315803D)],
          tileMode: TileMode.repeated,
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, glow);
    }

    // Crisp emerald arc with round caps
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 2 * math.pi,
        colors: [
          AppColors.goldSoft, // #BBF7D0
          AppColors.gold, // #4ADE80
          AppColors.goldDim, // #15803D
        ],
        tileMode: TileMode.repeated,
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.stroke != stroke;
}
