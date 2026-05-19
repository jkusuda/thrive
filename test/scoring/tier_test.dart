import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/tier.dart';
import 'package:thrive/widgets/plant.dart';

void main() {
  test('tier cutoffs', () {
    expect(scoreToTier(0.0), QualityTier.sprout);
    expect(scoreToTier(0.29), QualityTier.sprout);
    expect(scoreToTier(0.30), QualityTier.common);
    expect(scoreToTier(0.54), QualityTier.common);
    expect(scoreToTier(0.55), QualityTier.notable);
    expect(scoreToTier(0.79), QualityTier.notable);
    expect(scoreToTier(0.80), QualityTier.rare);
    expect(scoreToTier(1.0), QualityTier.rare);
  });

  test('seeds: base values', () {
    expect(tierToSeeds(QualityTier.sprout, 10), 5);
    expect(tierToSeeds(QualityTier.common, 10), 15);
    expect(tierToSeeds(QualityTier.notable, 10), 40);
    expect(tierToSeeds(QualityTier.rare, 10), 100);
  });

  test('seeds: +5 bonus when charLength > 150', () {
    expect(tierToSeeds(QualityTier.sprout, 151), 10);
    expect(tierToSeeds(QualityTier.rare, 200), 105);
    expect(tierToSeeds(QualityTier.sprout, 150), 5); // boundary: not >150
  });

  test('tier → plant kind', () {
    expect(tierToPlantKind(QualityTier.sprout), PlantKind.sprout);
    expect(tierToPlantKind(QualityTier.common), PlantKind.bush);
    expect(tierToPlantKind(QualityTier.notable), PlantKind.flower);
    expect(tierToPlantKind(QualityTier.rare), PlantKind.tree);
  });

  test('db string round trip', () {
    for (final t in QualityTier.values) {
      expect(tierFromDbString(tierToDbString(t)), t);
    }
  });
}
