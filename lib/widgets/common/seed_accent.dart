import 'package:flutter/material.dart';

import '../../theme/palette.dart';

class SeedAccent extends StatelessWidget {
  final double size;
  final Color color;
  const SeedAccent({super.key, this.size = 22, this.color = Palette.soil});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SeedPainter(color: color)),
    );
  }
}

class _SeedPainter extends CustomPainter {
  final Color color;
  _SeedPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.25;
    final ry = size.height * 0.35;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      Paint()..color = color,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      Paint()
        ..color = Palette.inkLine
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
    final hint = Path()
      ..moveTo(cx - 3, cy - 4)
      ..quadraticBezierTo(cx, cy, cx - 1, cy + 4);
    canvas.drawPath(
      hint,
      Paint()
        ..color = Palette.paperHi
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _SeedPainter old) => old.color != color;
}
