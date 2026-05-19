import 'combine.dart';
import 'length_score.dart';
import 'novelty_score.dart';
import 'specificity_score.dart';
import 'tier.dart';

class ScoreResult {
  final int charLength;
  final double lengthScore;
  final double specificityScore;
  final double noveltyScore;
  final double combined;
  final QualityTier tier;
  final int seedsAwarded;
  final String plantAssetId;

  const ScoreResult({
    required this.charLength,
    required this.lengthScore,
    required this.specificityScore,
    required this.noveltyScore,
    required this.combined,
    required this.tier,
    required this.seedsAwarded,
    required this.plantAssetId,
  });
}

/// Pure function: score [text] against [priorTexts] (most recent first,
/// up to ~30). No I/O — safe to call from any isolate.
ScoreResult scoreEntry(String text, List<String> priorTexts) {
  final charLen = text.length;
  final length = scoreLength(charLen);
  final specificity = scoreSpecificity(text);
  final novelty = scoreNovelty(text, priorTexts);
  final combined = combineScores(
    length: length,
    specificity: specificity,
    novelty: novelty,
  );
  final tier = scoreToTier(combined);
  return ScoreResult(
    charLength: charLen,
    lengthScore: length,
    specificityScore: specificity,
    noveltyScore: novelty,
    combined: combined,
    tier: tier,
    seedsAwarded: tierToSeeds(tier, charLen),
    plantAssetId: tierToPlantAssetId(tier),
  );
}
