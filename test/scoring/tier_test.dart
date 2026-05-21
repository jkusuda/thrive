import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/tier.dart';

void main() {
  test('tier cutoffs', () {
    expect(scoreToTier(0.0), QualityTier.common);
    expect(scoreToTier(0.29), QualityTier.common);
    expect(scoreToTier(0.30), QualityTier.uncommon);
    expect(scoreToTier(0.54), QualityTier.uncommon);
    expect(scoreToTier(0.55), QualityTier.rare);
    expect(scoreToTier(0.79), QualityTier.rare);
    expect(scoreToTier(0.80), QualityTier.exotic);
    expect(scoreToTier(1.0), QualityTier.exotic);
  });

  test('seeds: base values', () {
    expect(tierToSeeds(QualityTier.common, 10), 5);
    expect(tierToSeeds(QualityTier.uncommon, 10), 15);
    expect(tierToSeeds(QualityTier.rare, 10), 40);
    expect(tierToSeeds(QualityTier.exotic, 10), 100);
  });

  test('seeds: +5 bonus when charLength > 150', () {
    expect(tierToSeeds(QualityTier.common, 151), 10);
    expect(tierToSeeds(QualityTier.exotic, 200), 105);
    expect(tierToSeeds(QualityTier.common, 150), 5); // boundary: not >150
  });

  test('tier display name (rarity word)', () {
    expect(tierDisplayName(QualityTier.common), 'common');
    expect(tierDisplayName(QualityTier.uncommon), 'uncommon');
    expect(tierDisplayName(QualityTier.rare), 'rare');
    expect(tierDisplayName(QualityTier.exotic), 'exotic');
  });

  test('db string round trip', () {
    for (final t in QualityTier.values) {
      expect(tierFromDbString(tierToDbString(t)), t);
    }
  });

  test('db string fallback on unknown', () {
    expect(tierFromDbString('sprout'), QualityTier.common);
    expect(tierFromDbString('notable'), QualityTier.common);
    expect(tierFromDbString(''), QualityTier.common);
  });
}
