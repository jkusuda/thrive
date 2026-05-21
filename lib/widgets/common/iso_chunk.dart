import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import 'tier_marker.dart';

/// Decorative 2D-iso "plant" stand-in used by the auth-flow scenes
/// (entry/login/onboarding). The real garden uses VoxelGrid; this is just
/// a flavor visual rendered as colored placeholder squares on top of the
/// iso tile floor.
class PlacedPlant {
  final int i;
  final int j;
  final Color color;
  final double size;

  const PlacedPlant({
    required this.i,
    required this.j,
    required this.color,
    this.size = 24,
  });
}

/// Isometric voxel chunk — grass diamond + two soil sides + scattered plants.
/// Faithful to `HiIsoChunk` from `hifi-kit.jsx` (cellsX × cellsY = 4×4 by default).
class IsoChunk extends StatefulWidget {
  final double width;
  final double height;
  final int cellsX;
  final int cellsY;
  final List<PlacedPlant> plants;
  final bool showPath;

  const IsoChunk({
    super.key,
    this.width = 380,
    this.height = 340,
    this.cellsX = 4,
    this.cellsY = 4,
    this.plants = const [],
    this.showPath = true,
  });

  @override
  State<IsoChunk> createState() => _IsoChunkState();
}

class _IsoChunkState extends State<IsoChunk> with TickerProviderStateMixin {
  late final List<AnimationController> _fireflyCtrls;

  @override
  void initState() {
    super.initState();
    const durs = [2400, 3000, 2800];
    _fireflyCtrls = durs
        .map((ms) => AnimationController(
              vsync: this,
              duration: Duration(milliseconds: ms),
            )..repeat(reverse: true))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _fireflyCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: Listenable.merge(_fireflyCtrls),
        builder: (_, __) {
          return CustomPaint(
            painter: _IsoChunkPainter(
              cellsX: widget.cellsX,
              cellsY: widget.cellsY,
              plants: widget.plants,
              showPath: widget.showPath,
              fireflyT: _fireflyCtrls.map((c) => c.value).toList(growable: false),
            ),
          );
        },
      ),
    );
  }
}

class _IsoChunkPainter extends CustomPainter {
  final int cellsX;
  final int cellsY;
  final List<PlacedPlant> plants;
  final bool showPath;
  final List<double> fireflyT;

  static const double tileHalfWidth = 26;
  static const double tileHalfHeight = 13;
  static const double depth = 64;

  _IsoChunkPainter({
    required this.cellsX,
    required this.cellsY,
    required this.plants,
    required this.showPath,
    required this.fireflyT,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ox = size.width / 2;
    const oy = 40.0;

    final n = Offset(ox, oy);
    final e = Offset(ox + cellsX * tileHalfWidth, oy + cellsX * tileHalfHeight);
    final s = Offset(ox + (cellsX - cellsY) * tileHalfWidth,
        oy + (cellsX + cellsY) * tileHalfHeight);
    final w = Offset(ox - cellsY * tileHalfWidth, oy + cellsY * tileHalfHeight);
    final eb = Offset(e.dx, e.dy + depth);
    final sb = Offset(s.dx, s.dy + depth);
    final wb = Offset(w.dx, w.dy + depth);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(ox, oy + (cellsX + cellsY) * tileHalfHeight + depth + 6),
        width: cellsX * tileHalfWidth * 2 * 1.05,
        height: 20,
      ),
      Paint()..color = Palette.inkLine.withValues(alpha: 0.18),
    );

    _drawSoilFace(canvas, [w, s, sb, wb],
        topColor: const Color(0xFF9B7754), bottomColor: Palette.soilDk);
    _drawSoilStriations(canvas, w, sb);
    canvas.drawCircle(Offset(w.dx + 18, w.dy + 28), 2,
        Paint()..color = Palette.soilLo.withValues(alpha: 0.5));
    canvas.drawCircle(Offset(w.dx + 40, w.dy + 50), 1.5,
        Paint()..color = Palette.soilLo.withValues(alpha: 0.5));

    _drawSoilFace(canvas, [s, e, eb, sb],
        topColor: const Color(0xFFAC8861), bottomColor: const Color(0xFF7A5C3E));
    _drawSoilStriations(canvas, e, sb);
    canvas.drawCircle(Offset(e.dx - 22, e.dy + 32), 1.5,
        Paint()..color = Palette.soilLo.withValues(alpha: 0.5));

    _drawGrassTop(canvas, [n, e, s, w]);

    _drawTufts(canvas, ox, oy);

    final cloverWhite = Paint()..color = Palette.paperHi;
    canvas.drawCircle(Offset(ox - 18, oy + 26), 1.5, cloverWhite);
    canvas.drawCircle(Offset(ox + 22, oy + 14), 1.5, cloverWhite);
    final yellowDot = Paint()..color = Palette.petalYellow;
    canvas.drawCircle(Offset(ox + 8, oy + 70), 1.5, yellowDot);
    canvas.drawCircle(Offset(ox - 28, oy + 56), 1.4, yellowDot);

    if (showPath) {
      _drawStone(canvas, w.dx + 30, w.dy + 10, Palette.inkBone);
      _drawStone(canvas, w.dx + 60, w.dy + 22, const Color(0xFFB6AC97));
      _drawStone(canvas, w.dx + 92, w.dy + 34, Palette.inkBone);
    }

    final sorted = [...plants]..sort((a, b) => (a.i + a.j) - (b.i + b.j));
    for (final p in sorted) {
      final c = _tileCenter(ox, oy, p.i, p.j);
      drawTierMarker(
        canvas,
        cx: c.dx,
        cy: c.dy - p.size * 0.4,
        color: p.color,
        size: p.size,
      );
    }

    final fireflyPositions = [
      Offset(ox - 28, oy + 4),
      Offset(ox + 36, oy - 4),
      Offset(ox + 48, oy + 64),
    ];
    const fireflyRadii = [2.0, 1.6, 1.8];
    for (var i = 0; i < fireflyPositions.length; i++) {
      final op = 0.4 + 0.6 * fireflyT[i];
      canvas.drawCircle(fireflyPositions[i], fireflyRadii[i],
          Paint()..color = Palette.sun.withValues(alpha: op));
    }
  }

  Offset _tileCenter(double ox, double oy, int i, int j) => Offset(
        ox + (j - i) * tileHalfWidth,
        oy + (j + i + 1) * tileHalfHeight,
      );

  void _drawSoilFace(Canvas canvas, List<Offset> pts,
      {required Color topColor, required Color bottomColor}) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    path.close();
    final bounds = path.getBounds();
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(bounds);
    canvas.drawPath(path, fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Palette.inkLine
        ..strokeWidth = 1.4,
    );
  }

  void _drawGrassTop(Canvas canvas, List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    path.close();
    final bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFB7DAA1), Palette.mossSoft],
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Palette.mossDk
        ..strokeWidth = 1.4,
    );
  }

  void _drawSoilStriations(Canvas canvas, Offset corner, Offset opposite) {
    final stroke = Paint()
      ..color = const Color(0xFF3A2D1F).withValues(alpha: 0.45)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(corner.dx, corner.dy + 18),
        Offset(opposite.dx, opposite.dy - 22), stroke);
    canvas.drawLine(Offset(corner.dx, corner.dy + 36),
        Offset(opposite.dx, opposite.dy - 6), stroke);
    final thin = Paint()
      ..color = const Color(0xFF3A2D1F).withValues(alpha: 0.45)
      ..strokeWidth = 0.6;
    canvas.drawLine(Offset(corner.dx, corner.dy + 52),
        Offset(opposite.dx, opposite.dy + 12), thin);
  }

  void _drawStone(Canvas canvas, double cx, double cy, Color color) {
    final rect = Rect.fromCenter(center: Offset(cx, cy), width: 16, height: 8);
    canvas.drawOval(rect, Paint()..color = color);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Palette.soilLo
        ..strokeWidth = 0.8,
    );
  }

  void _drawTufts(Canvas canvas, double ox, double oy) {
    final stroke = Paint()
      ..color = Palette.mossDk.withValues(alpha: 0.5)
      ..strokeWidth = 0.8;
    for (var k = 0; k < 24; k++) {
      final i = (k * 7) % cellsX;
      final j = (k * 13) % cellsY;
      final center = _tileCenter(ox, oy, i, j);
      final dx = ((k * 31) % 20) - 10;
      final dy = ((k * 17) % 14) - 7;
      final px = center.dx + dx;
      final py = center.dy + dy;
      canvas.drawLine(Offset(px, py), Offset(px - 1.5, py - 3), stroke);
      canvas.drawLine(Offset(px, py), Offset(px + 1.5, py - 3), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _IsoChunkPainter old) {
    return old.cellsX != cellsX ||
        old.cellsY != cellsY ||
        old.plants != plants ||
        old.showPath != showPath ||
        old.fireflyT != fireflyT;
  }
}
