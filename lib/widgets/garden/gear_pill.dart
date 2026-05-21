import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

class GearPill extends StatelessWidget {
  final double size;
  const GearPill({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.paperHi, Palette.paperLo],
        ),
        border: Border.all(color: Palette.ink2, width: 1.5),
        boxShadow: [
          const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
          BoxShadow(
            color: Palette.scrimLight,
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: size * 0.55,
          height: size * 0.55,
          child: CustomPaint(painter: _GearPainter()),
        ),
      ),
    );
  }
}

/// Classic settings cog: 8 trapezoidal teeth around a body with a center hole.
class _GearPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = size.width * 0.48;
    final innerR = size.width * 0.36;
    final holeR = size.width * 0.13;

    const teeth = 8;
    const halfTooth = math.pi / teeth * 0.4;

    final gear = Path();
    for (var i = 0; i < teeth; i++) {
      final base = (i * 2 * math.pi) / teeth;

      final toothStart = base - halfTooth;
      final toothEnd = base + halfTooth;
      final gapEnd = base + (2 * math.pi / teeth) - halfTooth;

      if (i == 0) {
        gear.moveTo(
          cx + outerR * math.cos(toothStart),
          cy + outerR * math.sin(toothStart),
        );
      }
      gear.lineTo(
        cx + outerR * math.cos(toothEnd),
        cy + outerR * math.sin(toothEnd),
      );
      gear.lineTo(
        cx + innerR * math.cos(toothEnd),
        cy + innerR * math.sin(toothEnd),
      );
      gear.lineTo(
        cx + innerR * math.cos(gapEnd),
        cy + innerR * math.sin(gapEnd),
      );
      gear.lineTo(
        cx + outerR * math.cos(gapEnd),
        cy + outerR * math.sin(gapEnd),
      );
    }
    gear.close();

    final hole = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: holeR));

    final shape = Path.combine(PathOperation.difference, gear, hole);

    canvas.drawPath(shape, Paint()..color = Palette.inkLine);
  }

  @override
  bool shouldRepaint(covariant _GearPainter old) => false;
}
