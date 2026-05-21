import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

class LeafAccent extends StatelessWidget {
  final double size;
  final double rotateDeg;
  final Color color;

  const LeafAccent({
    super.key,
    this.size = 18,
    this.rotateDeg = 0,
    this.color = Palette.moss,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotateDeg * math.pi / 180,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _LeafPainter(color: color)),
      ),
    );
  }
}

class _LeafPainter extends CustomPainter {
  final Color color;
  _LeafPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20.0;
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = Palette.inkLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final leaf = Path()
      ..moveTo(4 * s, 16 * s)
      ..quadraticBezierTo(10 * s, 14 * s, 16 * s, 8 * s)
      ..quadraticBezierTo(14 * s, 2 * s, 4 * s, 4 * s)
      ..quadraticBezierTo(2 * s, 10 * s, 4 * s, 16 * s)
      ..close();
    canvas.drawPath(leaf, fill);
    canvas.drawPath(leaf, stroke);

    final vein = Path()
      ..moveTo(4 * s, 16 * s)
      ..quadraticBezierTo(9 * s, 11 * s, 16 * s, 8 * s);
    canvas.drawPath(
      vein,
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  @override
  bool shouldRepaint(covariant _LeafPainter old) => old.color != color;
}
