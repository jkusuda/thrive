/// Rarity tiers for gratitude entries.
///
/// Tier names double as the rarity word shown to the user ("common",
/// "uncommon", "rare", "exotic"). Each tier hosts a pool of plant species
/// — see `lib/core/plants/plant_species.dart`. The actual *plant* noun
/// (e.g. "Rose") lives on the species; this enum only encodes rarity.
enum QualityTier { common, uncommon, rare, exotic }

/// Maps combined score [0.0-1.0] to quality tier. Thresholds are calibrated
/// to reward thoughtful entries: most casual entries land in common/uncommon,
/// while specific + novel entries reach rare/exotic.
///
/// Cutoffs: <0.3 common · <0.55 uncommon · <0.8 rare · ≥0.8 exotic
QualityTier scoreToTier(double combined) {
  if (combined < 0.3) return QualityTier.common;
  if (combined < 0.55) return QualityTier.uncommon;
  if (combined < 0.8) return QualityTier.rare;
  return QualityTier.exotic;
}

/// Seeds awarded per tier. Values are balanced to create meaningful progression
/// while keeping totals reasonable (~1000 seeds = $1 IAP equivalent planned).
/// Base: 5/15/40/100. +5 bonus for entries >150 chars encourages detail.
int tierToSeeds(QualityTier tier, int charLength) {
  final base = switch (tier) {
    QualityTier.common => 5,
    QualityTier.uncommon => 15,
    QualityTier.rare => 40,
    QualityTier.exotic => 100,
  };
  return charLength > 150 ? base + 5 : base;
}

/// Rarity word for a tier. Used as the badge label on inventory cards and
/// the fallback title in the plant info sheet when no species is set.
/// (For the plant noun — "Rose", "Fern" — read `PlantSpecies.displayName`.)
String tierDisplayName(QualityTier tier) => switch (tier) {
      QualityTier.common => 'common',
      QualityTier.uncommon => 'uncommon',
      QualityTier.rare => 'rare',
      QualityTier.exotic => 'exotic',
    };

String tierToDbString(QualityTier t) => t.name;

/// Parses a tier from a DB string. Falls back to the lowest tier
/// (`common`) for any unrecognized string so we never crash on stale or
/// forward-compat values.
QualityTier tierFromDbString(String s) => QualityTier.values
    .firstWhere((t) => t.name == s, orElse: () => QualityTier.values.first);
