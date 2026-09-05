/// Shape that any object placeable on the garden grid must expose.
///
/// Both [PlantSpecies] and [DecorationSpecies] implement this so the
/// footprint helpers, ghost preview, and voxel_grid render path can stay
/// kind-agnostic. The only fields the consumers actually need are the
/// footprint dimensions, the `.glb` path, and the per-species scale
/// multiplier — everything else (tier, growth stages, price) lives on the
/// concrete type.
abstract class PlacedSpecies {
  /// Stable id persisted to the DB (e.g. `common_aloe_vera`,
  /// `decor_mossy_rock_large`). Never reused across kinds.
  String get id;

  /// `assets/models/...` path to the `.glb`. Nullable so unauthored plant
  /// species can still satisfy the interface; voxel_grid falls back to a
  /// colored cube. Decorations always have a model.
  String? get modelPath;

  /// Footprint width in grid cells along X. ≥ 1.
  int get cellWidth;

  /// Footprint depth in grid cells along Z. ≥ 1.
  int get cellDepth;

  /// Per-species multiplier applied on top of the auto-fit XZ scale.
  double get displayScale;
}
