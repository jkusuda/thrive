import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/text_styles.dart';

class InventoryFab extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  final bool isOpen;

  const InventoryFab({
    super.key,
    required this.count,
    required this.onTap,
    this.isOpen = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isOpen
                      ? const [Palette.leafChip, Palette.mossSoft]
                      : const [Palette.paperHi, Palette.paperLo],
                ),
                border: Border.all(color: Palette.mossDk, width: 1.5),
                boxShadow: [
                  const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
                  BoxShadow(
                    color: const Color(0xFF2E2A20).withValues(alpha: 0.18),
                    offset: const Offset(0, 5),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Center(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CustomPaint(painter: _BasketPainter()),
                ),
              ),
            ),
            if (count > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 20),
                  decoration: BoxDecoration(
                    color: Palette.clay,
                    border: Border.all(color: Palette.clayDk, width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Palette.clayDk, offset: Offset(0, 1.5)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$count',
                    style: AppText.nunito(
                      size: 11,
                      color: Palette.paperHi,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BasketPainter extends CustomPainter {
  const _BasketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Palette.mossDk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    // body
    final body = Path()
      ..moveTo(w * 0.15, h * 0.4)
      ..lineTo(w * 0.25, h * 0.85)
      ..lineTo(w * 0.75, h * 0.85)
      ..lineTo(w * 0.85, h * 0.4)
      ..close();
    canvas.drawPath(
      body,
      Paint()..color = Palette.leafChip.withValues(alpha: 0.6),
    );
    canvas.drawPath(body, p);
    // handle
    final handle = Path()
      ..moveTo(w * 0.27, h * 0.4)
      ..quadraticBezierTo(w * 0.5, h * 0.05, w * 0.73, h * 0.4);
    canvas.drawPath(handle, p);
    // weave
    canvas.drawLine(Offset(w * 0.18, h * 0.55), Offset(w * 0.82, h * 0.55), p);
  }

  @override
  bool shouldRepaint(covariant _BasketPainter old) => false;
}
