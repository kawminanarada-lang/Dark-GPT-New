import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Red swirl spiral painter — the DarkGPT mark (matches launcher icon).
class SpiralPainter extends CustomPainter {
  final Color color;
  final double glow;
  SpiralPainter(this.color, {this.glow = 0.35});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.42;
    final turns = 3.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round
      ..color = color;
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(glow * 0.35);
    final path = Path();
    const steps = 360;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final theta = t * turns * 2 * math.pi;
      final r = maxR * t;
      final p = Offset(
          center.dx + r * math.cos(theta), center.dy + r * math.sin(theta));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, paint);
    canvas.drawCircle(center, size.width * 0.035, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(SpiralPainter old) =>
      old.color != color || old.glow != glow;
}

/// Logo block: red swirl + "Dark" (white) + "GPT" (red) on transparent/black.
class DarkLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final Color accent;
  const DarkLogo({super.key, this.size = 72, this.showText = true, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
            border: Border.all(color: accent.withOpacity(0.35)),
            boxShadow: [
              BoxShadow(color: accent.withOpacity(0.35), blurRadius: 24, spreadRadius: 2),
            ],
          ),
          child: CustomPaint(painter: SpiralPainter(accent)),
        ),
        if (showText) ...[
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Colors.white,
              ),
              children: [
                const TextSpan(text: 'Dark'),
                TextSpan(text: 'GPT', style: TextStyle(color: accent)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
