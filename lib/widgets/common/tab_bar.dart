import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/text_styles.dart';

enum AppTab { journal, garden, shop }

class BottomTabBar extends StatelessWidget {
  final AppTab active;
  final bool hideMiddle;
  final ValueChanged<AppTab>? onTap;

  const BottomTabBar({
    super.key,
    required this.active,
    this.hideMiddle = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _TabItem(AppTab.journal, 'Journal', _IconKind.journal),
      _TabItem(AppTab.garden, 'Garden', _IconKind.garden),
      _TabItem(AppTab.shop, 'Shop', _IconKind.shop),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF0FFFCF4),
        border: Border(
          top: BorderSide(color: Color(0x2E4A4233), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((t) {
          final isActive = t.id == active;
          final isHidden = hideMiddle && t.id == AppTab.garden;
          final iconColor = isActive ? Palette.mossDk : Palette.ink2;
          return Opacity(
            opacity: isHidden ? 0 : 1,
            child: GestureDetector(
              onTap: isHidden ? null : () => onTap?.call(t.id),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isActive ? Palette.leafChip : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isActive
                              ? Palette.moss
                              : Palette.inkLine.withValues(alpha: 0.2),
                          width: 1,
                        ),
                        boxShadow: isActive
                            ? const [
                                BoxShadow(color: Palette.moss, offset: Offset(0, 2)),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CustomPaint(
                            painter: _TabIconPainter(kind: t.kind, color: iconColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.label,
                      style: AppText.patrickHand(
                        size: 12,
                        weight: isActive ? FontWeight.w700 : FontWeight.w400,
                        color: iconColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

enum _IconKind { journal, garden, shop }

class _TabItem {
  final AppTab id;
  final String label;
  final _IconKind kind;
  _TabItem(this.id, this.label, this.kind);
}

class _TabIconPainter extends CustomPainter {
  final _IconKind kind;
  final Color color;

  _TabIconPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Glyphs are drawn against a 14x14 viewbox; scale to fit any size.
    final s = size.width / 14;
    canvas.save();
    canvas.scale(s, s);
    switch (kind) {
      case _IconKind.journal:
        _journal(canvas);
        break;
      case _IconKind.garden:
        _garden(canvas);
        break;
      case _IconKind.shop:
        _shop(canvas);
        break;
    }
    canvas.restore();
  }

  void _journal(Canvas canvas) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(2.5, 2, 9, 10), const Radius.circular(1)),
      p,
    );
    final thin = Paint()
      ..color = color
      ..strokeWidth = 1.1;
    canvas.drawLine(const Offset(4.5, 5), const Offset(9.5, 5), thin);
    canvas.drawLine(const Offset(4.5, 7.5), const Offset(9.5, 7.5), thin);
    canvas.drawLine(const Offset(4.5, 10), const Offset(8, 10), thin);
  }

  void _garden(Canvas canvas) {
    final stem = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(7, 12), const Offset(7, 6), stem);

    final leafFill = Paint()..color = color.withValues(alpha: 0.18);
    final leafStroke = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final left = Path()
      ..moveTo(7, 8)
      ..quadraticBezierTo(3, 7, 2.5, 4)
      ..quadraticBezierTo(5.5, 4, 7, 7)
      ..close();
    canvas.drawPath(left, leafFill);
    canvas.drawPath(left, leafStroke);

    final right = Path()
      ..moveTo(7, 7)
      ..quadraticBezierTo(11, 6, 11.5, 3)
      ..quadraticBezierTo(8.5, 3, 7, 6)
      ..close();
    canvas.drawPath(right, leafFill);
    canvas.drawPath(right, leafStroke);

    canvas.drawLine(const Offset(4.5, 12), const Offset(9.5, 12), stem);
  }

  void _shop(Canvas canvas) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round;
    final body = Path()
      ..moveTo(3, 5)
      ..lineTo(4, 11)
      ..lineTo(10, 11)
      ..lineTo(11, 5)
      ..close();
    canvas.drawPath(body, p);
    final handle = Path()
      ..moveTo(5, 5)
      ..lineTo(5, 4)
      ..arcToPoint(const Offset(9, 4), radius: const Radius.circular(2))
      ..lineTo(9, 5);
    canvas.drawPath(handle, p);
  }

  @override
  bool shouldRepaint(covariant _TabIconPainter old) =>
      old.kind != kind || old.color != color;
}
