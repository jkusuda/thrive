// 2D tier badge used outside the 3D scene — inventory cards, journal
// calendar, shop tiles, the central plant button, the placing-mode finger
// ghost. Renders a small colored square keyed to the plant's quality tier.
// Shares its color palette with the 3D fallback cubes in voxel_grid.dart so
// authored and placeholder plants look consistent across the 2D/3D boundary.

import 'package:flutter/material.dart';

import '../../core/scoring/tier.dart';
import '../../theme/palette.dart';

/// Color used to represent a plant of the given quality tier. Same palette
/// as the colored cubes that voxel_grid.dart paints into the 3D grid.
// Positional mapping preserved across the sprout/common/notable/rare →
// common/uncommon/rare/exotic rename so existing gardens don't visibly
// re-color: index 0 stays leafLt, index 1 stays mossMid, etc.
Color tierMarkerColor(QualityTier tier) => switch (tier) {
      QualityTier.common => Palette.leafLt,
      QualityTier.uncommon => Palette.mossMid,
      QualityTier.rare => Palette.petalPink,
      QualityTier.exotic => Palette.petalYellow,
    };

/// Placeholder color for shop decorations (no tier — purple).
Color get decorationMarkerColor => Palette.deco;

/// Flat colored square with the cozy-style inkLine border. Used wherever
/// a 2D plant glyph fits better than a 3D model preview.
class TierMarker extends StatelessWidget {
  const TierMarker({
    super.key,
    required this.color,
    this.size = 40,
    this.borderWidth = 1.5,
  });

  /// Convenience: marker keyed by quality tier.
  TierMarker.forTier(QualityTier tier, {Key? key, double size = 40})
      : this(key: key, color: tierMarkerColor(tier), size: size);

  /// Convenience: purple decoration marker.
  const TierMarker.decoration({Key? key, double size = 40})
      : this(key: key, color: Palette.deco, size: size);

  final Color color;
  final double size;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final radius = (size * 0.18).clamp(4.0, 10.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Palette.inkLine, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: Palette.inkSoft.withValues(alpha: 0.6),
            offset: const Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
    );
  }
}

/// Canvas-side helper that mirrors [TierMarker] for use inside a
/// [CustomPainter] (e.g. iso_chunk.dart's plant overlay, the central plant
/// button on garden_screen). Draws a centered rounded square of [size] at
/// (cx, cy).
void drawTierMarker(
  Canvas canvas, {
  required double cx,
  required double cy,
  required Color color,
  double size = 24,
}) {
  final radius = (size * 0.18).clamp(4.0, 10.0);
  final rect = Rect.fromCenter(center: Offset(cx, cy), width: size, height: size);
  final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

  // Drop shadow first.
  final shadow = RRect.fromRectAndRadius(
    rect.shift(const Offset(0, 2)),
    Radius.circular(radius),
  );
  canvas.drawRRect(
    shadow,
    Paint()..color = Palette.inkSoft.withValues(alpha: 0.6),
  );

  // Fill + border.
  canvas.drawRRect(rrect, Paint()..color = color);
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = Palette.inkLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
}
