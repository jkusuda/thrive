import '../../widgets/plant.dart';

enum QualityTier { sprout, common, notable, rare }

/// Maps combined score [0.0-1.0] to quality tier. Thresholds are calibrated
/// to reward thoughtful entries: most casual entries land in sprout/common,
/// while specific + novel entries reach notable/rare.
///
/// Cutoffs: <0.3 sprout · <0.55 common · <0.8 notable · ≥0.8 rare
QualityTier scoreToTier(double combined) {
  if (combined < 0.3) return QualityTier.sprout;
  if (combined < 0.55) return QualityTier.common;
  if (combined < 0.8) return QualityTier.notable;
  return QualityTier.rare;
}

/// Seeds awarded per tier. Values are balanced to create meaningful progression
/// while keeping totals reasonable (~1000 seeds = $1 IAP equivalent planned).
/// Base: 5/15/40/100. +5 bonus for entries >150 chars encourages detail.
int tierToSeeds(QualityTier tier, int charLength) {
  final base = switch (tier) {
    QualityTier.sprout => 5,
    QualityTier.common => 15,
    QualityTier.notable => 40,
    QualityTier.rare => 100,
  };
  return charLength > 150 ? base + 5 : base;
}

/// Visual plant kind for each tier. sakura/mushroom/lantern reserved for
/// future variant rolls within a tier.
PlantKind tierToPlantKind(QualityTier tier) => switch (tier) {
      QualityTier.sprout => PlantKind.sprout,
      QualityTier.common => PlantKind.bush,
      QualityTier.notable => PlantKind.flower,
      QualityTier.rare => PlantKind.tree,
    };

String tierToDbString(QualityTier t) => t.name;

QualityTier tierFromDbString(String s) =>
    QualityTier.values.firstWhere((t) => t.name == s);

/// Placeholder asset id stored in entries.plant_asset_id until the real
/// sprite pipeline lands. For now: the PlantKind enum name.
String tierToPlantAssetId(QualityTier t) => tierToPlantKind(t).name;
