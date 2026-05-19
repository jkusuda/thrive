import '../core/scoring/scorer.dart';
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
  final String plantAssetId;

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
    required this.plantAssetId,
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
        qualityTier:
            tierFromDbString(json['quality_tier'] as String? ?? 'sprout'),
        seedsAwarded: (json['seeds_awarded'] as num?)?.toInt() ?? 0,
        plantAssetId: json['plant_asset_id'] as String? ?? '',
      );

  /// Insert payload — omits id/created_at (DB defaults handle them).
  static Map<String, dynamic> insertJson({
    required String userId,
    required String text,
    required ScoreResult score,
  }) =>
      {
        'user_id': userId,
        'text': text,
        'char_length': score.charLength,
        'specificity_score': score.specificityScore,
        'novelty_score': score.noveltyScore,
        'quality_tier': tierToDbString(score.tier),
        'seeds_awarded': score.seedsAwarded,
        'plant_asset_id': score.plantAssetId,
      };
}
