// Shared footprint geometry for both plant placements and placed
// decorations. The collision helpers below operate on primitive grid
// coords + cell dimensions so the same logic checks both kinds via a
// merged `Iterable<OccupiedFootprint>`.

class OccupiedFootprint {
  final String id;
  final int gridX;
  final int gridY;
  final int cellWidth;
  final int cellDepth;
  /// 0..3 — 90° CCW steps from the authored facing. Odd values swap the
  /// effective `cellWidth ↔ cellDepth` extent for collision math.
  final int rotation;

  const OccupiedFootprint({
    required this.id,
    required this.gridX,
    required this.gridY,
    required this.cellWidth,
    required this.cellDepth,
    this.rotation = 0,
  });
}

/// Effective grid extent for a footprint at the given rotation. Even
/// rotations preserve `(cellWidth, cellDepth)`; odd rotations swap them.
({int w, int d}) rotatedDims(int cellWidth, int cellDepth, int rotation) =>
    rotation.isOdd
        ? (w: cellDepth, d: cellWidth)
        : (w: cellWidth, d: cellDepth);

/// Cells (gx, gy) covered when a (`width` × `depth`) footprint is anchored at
/// (`anchorX`, `anchorY`). A 1×1 returns just the anchor; a 2×2 at (0,0)
/// returns the four cells from (0,0) to (1,1).
Iterable<({int gx, int gy})> cellsCoveredBy(
  int anchorX,
  int anchorY,
  int width,
  int depth,
) sync* {
  for (int dx = 0; dx < width; dx++) {
    for (int dy = 0; dy < depth; dy++) {
      yield (gx: anchorX + dx, gy: anchorY + dy);
    }
  }
}

/// True when every cell in the candidate footprint is free of any existing
/// footprint in [occupied], excluding the one with id [ignoreId] (so a
/// move-to-itself doesn't false-positive on overlap).
bool footprintIsFree(
  int anchorX,
  int anchorY,
  int width,
  int depth,
  Iterable<OccupiedFootprint> occupied, {
  String? ignoreId,
}) {
  final candidate = cellsCoveredBy(anchorX, anchorY, width, depth).toSet();
  for (final o in occupied) {
    if (o.id == ignoreId) continue;
    final (:w, :d) = rotatedDims(o.cellWidth, o.cellDepth, o.rotation);
    for (int dx = 0; dx < w; dx++) {
      for (int dy = 0; dy < d; dy++) {
        if (candidate.contains((gx: o.gridX + dx, gy: o.gridY + dy))) {
          return false;
        }
      }
    }
  }
  return true;
}

/// True when the candidate footprint fits within a [rows] × [cols] grid.
bool footprintIsInBounds(
  int anchorX,
  int anchorY,
  int width,
  int depth, {
  required int rows,
  required int cols,
}) {
  if (anchorX < 0 || anchorY < 0) return false;
  if (anchorX + width > cols) return false;
  if (anchorY + depth > rows) return false;
  return true;
}
