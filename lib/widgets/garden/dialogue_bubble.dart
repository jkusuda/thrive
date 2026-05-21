import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/text_styles.dart';

/// Cream speech bubble with an optional triangular tail. Matches `HiDialogue`.
class DialogueBubble extends StatelessWidget {
  final String text;
  final double fontSize;
  final bool tailBottom;
  final bool showTail;

  const DialogueBubble({
    super.key,
    required this.text,
    this.fontSize = 16,
    this.tailBottom = true,
    this.showTail = true,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Palette.inkLine, width: 1.5),
      ),
      child: Text(
        text,
        style: AppText.patrickHand(
          size: fontSize,
          color: Palette.ink,
          height: 1.3,
        ),
      ),
    );
    if (!showTail) return box;
    return CustomPaint(
      painter: _TailPainter(tailBottom: tailBottom),
      child: box,
    );
  }
}

class _TailPainter extends CustomPainter {
  final bool tailBottom;
  _TailPainter({required this.tailBottom});

  @override
  void paint(Canvas canvas, Size size) {
    const tailHalf = 7.0;
    final cx = size.width / 2;
    final y = tailBottom ? size.height : 0.0;
    final dir = tailBottom ? 1.0 : -1.0;

    final fill = Paint()..color = Palette.paperHi;
    final stroke = Paint()
      ..color = Palette.inkLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Inset the tail's base into the bubble so the fill fully covers the
    // bubble's 1.5px border (otherwise antialiasing exposes a seam).
    const inset = 2.0;
    final tail = Path()
      ..moveTo(cx - tailHalf, y - dir * inset)
      ..lineTo(cx + tailHalf, y - dir * inset)
      ..lineTo(cx, y + dir * tailHalf)
      ..close();

    canvas.drawPath(tail, fill);
    // Only the two outer edges should show ink; the bubble border covers the top.
    final edge = Path()
      ..moveTo(cx - tailHalf, y - dir * inset)
      ..lineTo(cx, y + dir * tailHalf)
      ..lineTo(cx + tailHalf, y - dir * inset);
    canvas.drawPath(edge, stroke);
  }

  @override
  bool shouldRepaint(covariant _TailPainter old) =>
      old.tailBottom != tailBottom;
}
