enum GrowthStage { seed, sprout, bud, bloom }

/// Hours of effective age at which a placement reaches each stage.
/// Effective age = (now - placedAt) + growthBoostHours.
///
/// Thresholds are spaced to create visible progression over ~1.5 days,
/// encouraging daily return visits without requiring constant attention.
const _stageThresholdsHours = <GrowthStage, int>{
  GrowthStage.seed: 0,
  GrowthStage.sprout: 12,
  GrowthStage.bud: 24,
  GrowthStage.bloom: 36,
};

/// Cooldown between gratitude interactions. 24 hours encourages daily
/// engagement without allowing spam.
const _gratitudeCooldown = Duration(hours: 24);

class Placement {
  final String id;
  final String userId;
  final String sourceEntryId;
  final int gridX;
  final int gridY;
  final DateTime placedAt;
  final int growthBoostHours;
  final DateTime? lastGratitudeAt;
  /// Cardinal-aligned yaw, in 90° CCW steps from the authored facing.
  /// 0 = base, 1 = 90° CCW, 2 = 180°, 3 = 270° CCW. For non-square
  /// footprints, odd values swap `cellWidth ↔ cellDepth` for collision.
  final int rotation;

  const Placement({
    required this.id,
    required this.userId,
    required this.sourceEntryId,
    required this.gridX,
    required this.gridY,
    required this.placedAt,
    required this.growthBoostHours,
    required this.lastGratitudeAt,
    this.rotation = 0,
  });

  Duration effectiveAge(DateTime now) =>
      now.difference(placedAt) + Duration(hours: growthBoostHours);

  GrowthStage stageAt(DateTime now) {
    final hours = effectiveAge(now).inHours;
    if (hours >= _stageThresholdsHours[GrowthStage.bloom]!) {
      return GrowthStage.bloom;
    }
    if (hours >= _stageThresholdsHours[GrowthStage.bud]!) return GrowthStage.bud;
    if (hours >= _stageThresholdsHours[GrowthStage.sprout]!) {
      return GrowthStage.sprout;
    }
    return GrowthStage.seed;
  }

  /// Remaining time until the next stage. Zero when already at bloom.
  Duration timeToNextStage(DateTime now) {
    final stage = stageAt(now);
    if (stage == GrowthStage.bloom) return Duration.zero;
    final next = GrowthStage.values[stage.index + 1];
    final target = Duration(hours: _stageThresholdsHours[next]!);
    final remaining = target - effectiveAge(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool canExpressGratitude(DateTime now) {
    final last = lastGratitudeAt;
    if (last == null) return true;
    return now.difference(last) >= _gratitudeCooldown;
  }

  /// Creates a copy with updated mutable fields. Identity fields (id, userId,
  /// sourceEntryId, placedAt) are immutable and cannot be changed.
  Placement copyWith({
    int? gridX,
    int? gridY,
    int? growthBoostHours,
    DateTime? lastGratitudeAt,
    int? rotation,
  }) =>
      Placement(
        id: id,
        userId: userId,
        sourceEntryId: sourceEntryId,
        gridX: gridX ?? this.gridX,
        gridY: gridY ?? this.gridY,
        placedAt: placedAt,
        growthBoostHours: growthBoostHours ?? this.growthBoostHours,
        lastGratitudeAt: lastGratitudeAt ?? this.lastGratitudeAt,
        rotation: rotation ?? this.rotation,
      );

  factory Placement.fromJson(Map<String, dynamic> json) => Placement(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        sourceEntryId: json['source_entry_id'] as String,
        gridX: (json['grid_x'] as num).toInt(),
        gridY: (json['grid_y'] as num).toInt(),
        placedAt: DateTime.parse(json['placed_at'] as String),
        growthBoostHours: (json['growth_boost_hours'] as num?)?.toInt() ?? 0,
        lastGratitudeAt: json['last_gratitude_at'] == null
            ? null
            : DateTime.parse(json['last_gratitude_at'] as String),
        rotation: (json['rotation'] as num?)?.toInt() ?? 0,
      );

  static Map<String, dynamic> insertJson({
    required String userId,
    required String entryId,
    required int gridX,
    required int gridY,
  }) =>
      {
        'user_id': userId,
        'source_entry_id': entryId,
        'grid_x': gridX,
        'grid_y': gridY,
      };
}
