import '../core/scoring/tier.dart';

class Entry {
  final String id;
  final String userId;
  final String text;
  final DateTime createdAt;
  final int charLength;
  final double specificityScore;
  final double noveltyScore;
  final QualityTier qualityTier;
  final int seedsAwarded;

  /// Species id assigned at submit time — references a row in the
  /// `lib/core/plants/plant_species.dart` catalog. Nullable only to tolerate
  /// rows written before the species rollout in dev; backfilled in prod.
  final String? plantSpeciesId;

  const Entry({
    required this.id,
    required this.userId,
    required this.text,
    required this.createdAt,
    required this.charLength,
    required this.specificityScore,
    required this.noveltyScore,
    required this.qualityTier,
    required this.seedsAwarded,
    required this.plantSpeciesId,
  });

  factory Entry.fromJson(Map<String, dynamic> json) => Entry(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        charLength: (json['char_length'] as num?)?.toInt() ?? 0,
        specificityScore:
            (json['specificity_score'] as num?)?.toDouble() ?? 0.0,
        noveltyScore: (json['novelty_score'] as num?)?.toDouble() ?? 0.0,
        qualityTier: json['quality_tier'] is String
            ? tierFromDbString(json['quality_tier'] as String)
            : QualityTier.values.first,
        seedsAwarded: (json['seeds_awarded'] as num?)?.toInt() ?? 0,
        plantSpeciesId: json['plant_species_id'] as String?,
      );
}
