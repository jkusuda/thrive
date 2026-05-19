import 'package:flutter/material.dart';

import '../theme/palette.dart';

enum PlantKind { sprout, bush, flower, tree, sakura, mushroom, lantern, pebble }

/// Draws a single plant of [kind] centered at (cx, cy) on [canvas], using
/// [scale] to size it. Matches the SVG shapes in `hifi-kit.jsx` so the iso
/// chunk and standalone plant widget render identically.
void drawPlant(
  Canvas canvas, {
  required double cx,
  required double cy,
  required PlantKind kind,
  Color tone = Palette.petalPink,
  double scale = 1.0,
}) {
  double t(double n) => n * scale;
  Paint fill(Color c) => Paint()..color = c;
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;
  void ellipse(double x, double y, double rx, double ry, Paint p) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      p,
    );
  }

  switch (kind) {
    case PlantKind.sprout:
      ellipse(cx, cy + 1, t(7), t(2),
          fill(Palette.inkLine.withValues(alpha: 0.18)));
      canvas.drawLine(Offset(cx, cy), Offset(cx, cy - t(13)),
          stroke(Palette.mossDk, 1.6));
      ellipse(cx - t(4), cy - t(11), t(5), t(3.5), fill(Palette.leafLt));
      ellipse(cx - t(4), cy - t(11), t(5), t(3.5),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx + t(4), cy - t(15), t(5), t(3.5), fill(Palette.leafHi));
      ellipse(cx + t(4), cy - t(15), t(5), t(3.5),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx - t(3.5), cy - t(11.5), t(1.5), t(0.8),
          fill(Colors.white.withValues(alpha: 0.45)));
      return;

    case PlantKind.bush:
      ellipse(cx, cy + t(2), t(11), t(2.5),
          fill(Palette.inkLine.withValues(alpha: 0.18)));
      ellipse(cx, cy - t(7), t(11), t(8), fill(Palette.mossMid));
      ellipse(cx, cy - t(7), t(11), t(8), stroke(Palette.mossDk, 1.1));
      ellipse(cx - t(5), cy - t(12), t(6), t(4.5), fill(Palette.mossSoft));
      ellipse(cx - t(5), cy - t(12), t(6), t(4.5),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx + t(5), cy - t(14), t(6), t(4.5), fill(Palette.leafLt));
      ellipse(cx + t(5), cy - t(14), t(6), t(4.5),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx + t(2), cy - t(9), t(4), t(3),
          fill(Palette.leafHi.withValues(alpha: 0.7)));
      ellipse(cx - t(6), cy - t(11), t(2), t(1),
          fill(Colors.white.withValues(alpha: 0.35)));
      return;

    case PlantKind.flower:
      ellipse(cx, cy + t(1), t(6), t(2),
          fill(Palette.inkLine.withValues(alpha: 0.18)));
      final stem = Path()
        ..moveTo(cx, cy)
        ..quadraticBezierTo(cx - t(2), cy - t(10), cx, cy - t(20));
      canvas.drawPath(stem, stroke(Palette.mossDk, 1.6));
      ellipse(cx - t(3), cy - t(11), t(3), t(1.4), fill(Palette.moss));
      ellipse(cx - t(3), cy - t(11), t(3), t(1.4),
          stroke(Palette.mossDk, 0.7));
      final petals = [
        Offset(-t(5), -t(21)),
        Offset(t(5), -t(21)),
        Offset(0, -t(26)),
        Offset(-t(3), -t(16)),
        Offset(t(3), -t(16)),
      ];
      for (final p in petals) {
        canvas.drawCircle(Offset(cx + p.dx, cy + p.dy), t(3.5), fill(tone));
        canvas.drawCircle(Offset(cx + p.dx, cy + p.dy), t(3.5),
            stroke(Palette.stemRed, 0.7));
      }
      canvas.drawCircle(Offset(cx, cy - t(21)), t(2.6),
          fill(Palette.petalYellow));
      canvas.drawCircle(Offset(cx, cy - t(21)), t(2.6),
          stroke(Palette.stemRed, 0.7));
      canvas.drawCircle(Offset(cx - t(0.7), cy - t(21.7)), t(0.7),
          fill(Colors.white.withValues(alpha: 0.7)));
      return;

    case PlantKind.tree:
      ellipse(cx, cy + t(2), t(13), t(3),
          fill(Palette.inkLine.withValues(alpha: 0.22)));
      final trunk = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - t(2.5), cy - t(16), t(5), t(16)),
          const Radius.circular(1));
      canvas.drawRRect(trunk, fill(Palette.soil));
      canvas.drawRRect(trunk, stroke(Palette.soilLo, 0.9));
      ellipse(cx, cy - t(24), t(13), t(11), fill(Palette.mossMid));
      ellipse(cx, cy - t(24), t(13), t(11), stroke(Palette.mossDk, 1.1));
      ellipse(cx - t(5), cy - t(29), t(5.5), t(4), fill(Palette.mossSoft));
      ellipse(cx - t(5), cy - t(29), t(5.5), t(4),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx + t(5), cy - t(22), t(4), t(3), fill(Palette.leafLt));
      ellipse(cx + t(5), cy - t(22), t(4), t(3),
          stroke(Palette.mossDk, 0.9));
      ellipse(cx - t(3), cy - t(20), t(2), t(1.5),
          fill(Palette.leafHi.withValues(alpha: 0.7)));
      ellipse(cx - t(4), cy - t(28), t(2), t(1),
          fill(Colors.white.withValues(alpha: 0.4)));
      return;

    case PlantKind.sakura:
      ellipse(cx, cy + t(2), t(13), t(3),
          fill(Palette.inkLine.withValues(alpha: 0.22)));
      final trunk = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - t(2.5), cy - t(16), t(5), t(16)),
          const Radius.circular(1));
      canvas.drawRRect(trunk, fill(Palette.soil));
      canvas.drawRRect(trunk, stroke(Palette.soilLo, 0.9));
      ellipse(cx, cy - t(24), t(13), t(11), fill(Palette.petalBlush));
      ellipse(cx, cy - t(24), t(13), t(11), stroke(Palette.petalRose, 1));
      ellipse(cx - t(5), cy - t(29), t(5.5), t(4), fill(Palette.petalLight));
      ellipse(cx - t(5), cy - t(29), t(5.5), t(4),
          stroke(Palette.petalRose, 0.9));
      ellipse(cx + t(5), cy - t(22), t(4), t(3), fill(Palette.petalPale));
      ellipse(cx + t(5), cy - t(22), t(4), t(3),
          stroke(Palette.petalRose, 0.9));
      canvas.drawCircle(Offset(cx + t(9), cy - t(14)), 1,
          fill(Palette.petalPale.withValues(alpha: 0.85)));
      canvas.drawCircle(Offset(cx - t(11), cy - t(10)), 0.9,
          fill(Palette.petalLight.withValues(alpha: 0.85)));
      return;

    case PlantKind.mushroom:
      ellipse(cx, cy + t(2), t(7), t(2),
          fill(Palette.inkLine.withValues(alpha: 0.18)));
      final stem = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - t(2.5), cy - t(9), t(5), t(9)),
          const Radius.circular(1));
      canvas.drawRRect(stem, fill(const Color(0xFFFFF6E5)));
      canvas.drawRRect(stem, stroke(Palette.soilLo, 0.9));
      final cap = Path()
        ..moveTo(cx - t(9), cy - t(9))
        ..quadraticBezierTo(cx, cy - t(16), cx + t(9), cy - t(9))
        ..close();
      canvas.drawPath(cap, fill(tone));
      canvas.drawPath(cap, stroke(Palette.stemRed, 0.9));
      canvas.drawCircle(Offset(cx - t(3), cy - t(11)), 1.4,
          fill(Palette.paperHi));
      canvas.drawCircle(Offset(cx + t(2.5), cy - t(10)), 1,
          fill(Palette.paperHi));
      return;

    case PlantKind.lantern:
      ellipse(cx, cy + t(2), t(8), t(2),
          fill(Palette.inkLine.withValues(alpha: 0.22)));
      canvas.drawRect(Rect.fromLTWH(cx - t(2), cy - t(20), t(4), t(20)),
          fill(Palette.soilLo));
      ellipse(cx, cy - t(18), t(7), t(6), fill(Palette.lantern));
      ellipse(cx, cy - t(18), t(7), t(6), stroke(Palette.soilLo, 1));
      canvas.drawRect(Rect.fromLTWH(cx - t(7), cy - t(20), t(14), 1.5),
          fill(Palette.soilLo));
      canvas.drawRect(Rect.fromLTWH(cx - t(7), cy - t(16), t(14), 1.5),
          fill(Palette.soilLo));
      canvas.drawCircle(Offset(cx, cy - t(18)), t(3),
          fill(const Color(0xFFFFE89D).withValues(alpha: 0.9)));
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE89D).withValues(alpha: 0.55),
            const Color(0xFFFFE89D).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(
            center: Offset(cx, cy - t(18)), radius: t(13)));
      canvas.drawCircle(Offset(cx, cy - t(18)), t(13), glow);
      return;

    case PlantKind.pebble:
      ellipse(cx, cy + t(0.5), t(6), t(3), fill(const Color(0xFF9C9080)));
      ellipse(cx, cy + t(0.5), t(6), t(3), stroke(Palette.soilLo, 0.8));
      ellipse(cx - t(1.5), cy - t(1), t(2), t(1),
          fill(Palette.inkBone.withValues(alpha: 0.7)));
      return;
  }
}

/// Standalone plant widget — wraps [drawPlant] in a CustomPaint.
class Plant extends StatelessWidget {
  final PlantKind kind;
  final double size;
  final Color tone;
  final double scale;

  const Plant({
    super.key,
    required this.kind,
    this.size = 40,
    this.tone = Palette.petalPink,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PlantPainter(kind: kind, tone: tone, scale: scale),
      ),
    );
  }
}

class _PlantPainter extends CustomPainter {
  final PlantKind kind;
  final Color tone;
  final double scale;

  _PlantPainter({required this.kind, required this.tone, required this.scale});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.85;
    final s = scale * (size.width / 40);
    drawPlant(canvas, cx: cx, cy: cy, kind: kind, tone: tone, scale: s);
  }

  @override
  bool shouldRepaint(covariant _PlantPainter old) =>
      old.kind != kind || old.tone != tone || old.scale != scale;
}
