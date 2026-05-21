import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// White pill button matching the Apple HIG "Sign in" style — Google variant.
/// Reused with a different [label] on the returning-user login screen.
class GoogleSignInButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;

  const GoogleSignInButton({
    super.key,
    this.label = 'Sign in with Google',
    this.onTap,
  });

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: _pressed ? Palette.paperLo : Palette.paperHi,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Palette.inkSoft,
              offset: Offset(0, _pressed ? 1 : 3),
            ),
            BoxShadow(
              color: const Color(0xFF2E2A20).withValues(alpha: 0.20),
              offset: Offset(0, _pressed ? 3 : 5),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CustomPaint(painter: _GoogleLogoPainter()),
            ),
            const SizedBox(width: 10),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Palette.ink,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Google "G" logo: four coloured donut segments with a horizontal bar gap on
// the right. Segments are drawn as Path arcs (outer + inner, closed) so the
// donut shape is filled rather than stroked.
class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20.0;
    final center = Offset(10 * s, 10 * s);
    final outerR = 9.5 * s;
    final innerR = 5.8 * s;

    void drawSegment(Color color, double startDeg, double sweepDeg) {
      final startRad = startDeg * math.pi / 180;
      final sweepRad = sweepDeg * math.pi / 180;
      final path = Path()
        ..arcTo(
          Rect.fromCircle(center: center, radius: outerR),
          startRad, sweepRad, false,
        )
        ..arcTo(
          Rect.fromCircle(center: center, radius: innerR),
          startRad + sweepRad, -sweepRad, false,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    // Angles: 0° = right, clockwise. Gap (bar opening): 330° → 30° (60°).
    drawSegment(const Color(0xFFEA4335), 30, 120);  // Red
    drawSegment(const Color(0xFFFBBC05), 150, 30);  // Yellow
    drawSegment(const Color(0xFF34A853), 180, 90);  // Green
    drawSegment(const Color(0xFF4285F4), 270, 60);  // Blue

    // Horizontal bar (blue) fills the gap on the right side
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(9 * s, 8.0 * s, 10.5 * s, 4.0 * s),
        Radius.circular(1.5 * s),
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleLogoPainter old) => false;
}
