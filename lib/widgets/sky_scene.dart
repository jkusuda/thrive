import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Daytime sky gradient with a soft sun, two clouds, and a small butterfly.
class SkyScene extends StatelessWidget {
  const SkyScene({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.35, 0.75, 1],
                  colors: [
                    Palette.skyTop,
                    Palette.skyMist,
                    Palette.skyMid,
                    Palette.skyLo,
                  ],
                ),
              ),
            ),
          ),
          // Sun
          Positioned(
            top: 78,
            right: 38,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Palette.sun, Palette.sunDeep],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Palette.sunDeep.withValues(alpha: 0.45),
                    blurRadius: 30,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          const Positioned(top: 92, left: 30, child: _Cloud(width: 80, opacity: 0.85)),
          const Positioned(
              top: 140, right: 90, child: _Cloud(width: 60, opacity: 0.7)),
          const Positioned(top: 200, left: 60, child: _Butterfly()),
        ],
      ),
    );
  }
}

class _Cloud extends StatelessWidget {
  final double width;
  final double opacity;
  const _Cloud({required this.width, required this.opacity});

  @override
  Widget build(BuildContext context) {
    final h = width * 0.275;
    return SizedBox(
      width: width,
      height: h,
      child: CustomPaint(
        painter: _CloudPainter(opacity: opacity),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  final double opacity;
  _CloudPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Palette.paperHi.withValues(alpha: opacity);
    // Three overlapping ellipses, proportions match the SVG.
    final w = size.width;
    final h = size.height;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.18, h * 0.6),
        width: w * 0.35,
        height: h * 0.65,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.4, h * 0.45),
        width: w * 0.4,
        height: h * 0.82,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.7, h * 0.6),
        width: w * 0.33,
        height: h * 0.65,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CloudPainter old) => old.opacity != opacity;
}

class _Butterfly extends StatelessWidget {
  const _Butterfly();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 14,
      child: CustomPaint(painter: _ButterflyPainter()),
    );
  }
}

class _ButterflyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = Palette.stemRed
      ..strokeWidth = 0.6;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(5, 7), width: 8, height: 10),
      Paint()..color = Palette.claySoft,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(5, 7), width: 8, height: 10),
      stroke,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(15, 7), width: 8, height: 10),
      Paint()..color = Palette.clayBlush,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(15, 7), width: 8, height: 10),
      stroke,
    );
    canvas.drawLine(
      const Offset(10, 3),
      const Offset(10, 11),
      Paint()
        ..color = const Color(0xFF3A2D1F)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ButterflyPainter old) => false;
}
