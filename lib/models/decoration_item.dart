/// One owned decoration. Transitions between **inventory** (gridX/gridY/
/// placedAt all null) and **placed on the garden** (all three set) via
/// `place` / `unearth` mutations on `DecorationsProvider`. The id is stable
/// across the transition so the same owned copy can be moved on and off the
/// grid without losing identity.
class DecorationItem {
  final String id;
  final String userId;
  final String speciesId;
  final DateTime acquiredAt;
  final int? gridX;
  final int? gridY;
  final DateTime? placedAt;
  /// 90° CCW steps from the authored facing (0..3). Persisted even for
  /// inventory rows (default 0) so the schema stays uniform.
  final int rotation;

  const DecorationItem({
    required this.id,
    required this.userId,
    required this.speciesId,
    required this.acquiredAt,
    required this.gridX,
    required this.gridY,
    required this.placedAt,
    this.rotation = 0,
  });

  bool get isPlaced => gridX != null && gridY != null && placedAt != null;

  DecorationItem copyWith({
    int? gridX,
    int? gridY,
    DateTime? placedAt,
    int? rotation,
    bool clearPlacement = false,
  }) {
    if (clearPlacement) {
      return DecorationItem(
        id: id,
        userId: userId,
        speciesId: speciesId,
        acquiredAt: acquiredAt,
        gridX: null,
        gridY: null,
        placedAt: null,
        rotation: rotation ?? this.rotation,
      );
    }
    return DecorationItem(
      id: id,
      userId: userId,
      speciesId: speciesId,
      acquiredAt: acquiredAt,
      gridX: gridX ?? this.gridX,
      gridY: gridY ?? this.gridY,
      placedAt: placedAt ?? this.placedAt,
      rotation: rotation ?? this.rotation,
    );
  }

  factory DecorationItem.fromJson(Map<String, dynamic> json) => DecorationItem(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        speciesId: json['species_id'] as String,
        acquiredAt: DateTime.parse(json['acquired_at'] as String),
        gridX: (json['grid_x'] as num?)?.toInt(),
        gridY: (json['grid_y'] as num?)?.toInt(),
        placedAt: json['placed_at'] == null
            ? null
            : DateTime.parse(json['placed_at'] as String),
        rotation: (json['rotation'] as num?)?.toInt() ?? 0,
      );
}
