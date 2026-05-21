import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Black pill button that matches the Apple HIG "Sign in with Apple" style.
/// Reused with a different [label] on the returning-user login screen.
class AppleSignInButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;

  const AppleSignInButton({
    super.key,
    this.label = 'Sign in with Apple',
    this.onTap,
  });

  @override
  State<AppleSignInButton> createState() => _AppleSignInButtonState();
}

class _AppleSignInButtonState extends State<AppleSignInButton> {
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
          color: _pressed ? const Color(0xFF1C1C1C) : Colors.black,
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
              child: CustomPaint(painter: _AppleLogoPainter()),
            ),
            const SizedBox(width: 10),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Palette.paperHi,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Apple logo path: transcribed from standard 18×18 SVG viewBox.
// Body is the main apple shape; leaf is the small stem-nub at top-right.
class _AppleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 18.0;
    final paint = Paint()..color = Palette.paperHi;

    final body = Path()
      ..moveTo(13.5 * s, 9.6 * s)
      ..cubicTo(13.5 * s, 7.3 * s, 15.4 * s, 6.2 * s, 15.5 * s, 6.1 * s)
      ..cubicTo(14.4 * s, 4.5 * s, 12.7 * s, 4.3 * s, 12.1 * s, 4.2 * s)
      ..cubicTo(10.7 * s, 4.1 * s, 9.3 * s, 5.1 * s, 8.5 * s, 5.1 * s)
      ..cubicTo(7.8 * s, 5.1 * s, 6.6 * s, 4.3 * s, 5.4 * s, 4.3 * s)
      ..cubicTo(3.8 * s, 4.3 * s, 2.4 * s, 5.2 * s, 1.6 * s, 6.7 * s)
      ..cubicTo(0.0, 9.5 * s, 1.2 * s, 13.7 * s, 2.8 * s, 16.0 * s)
      ..cubicTo(3.6 * s, 17.1 * s, 4.5 * s, 18.4 * s, 5.7 * s, 18.3 * s)
      ..cubicTo(6.9 * s, 18.2 * s, 7.3 * s, 17.5 * s, 8.7 * s, 17.5 * s)
      ..cubicTo(10.1 * s, 17.5 * s, 10.5 * s, 18.3 * s, 11.7 * s, 18.2 * s)
      ..cubicTo(13.0 * s, 18.2 * s, 13.8 * s, 17.1 * s, 14.6 * s, 15.9 * s)
      ..cubicTo(15.5 * s, 14.6 * s, 15.9 * s, 13.3 * s, 15.9 * s, 13.2 * s)
      ..cubicTo(15.8 * s, 13.2 * s, 13.5 * s, 12.3 * s, 13.5 * s, 9.6 * s)
      ..close();

    final leaf = Path()
      ..moveTo(11.5 * s, 2.5 * s)
      ..cubicTo(12.1 * s, 1.8 * s, 12.5 * s, 0.7 * s, 12.4 * s, -0.3 * s)
      ..cubicTo(11.5 * s, -0.3 * s, 10.5 * s, 0.3 * s, 9.9 * s, 1.0 * s)
      ..cubicTo(9.3 * s, 1.6 * s, 8.8 * s, 2.7 * s, 8.9 * s, 3.7 * s)
      ..cubicTo(9.9 * s, 3.8 * s, 10.9 * s, 3.2 * s, 11.5 * s, 2.5 * s)
      ..close();

    canvas.drawPath(body, paint);
    canvas.drawPath(leaf, paint);
  }

  @override
  bool shouldRepaint(covariant _AppleLogoPainter old) => false;
}
