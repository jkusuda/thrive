import '../models/entry.dart';
import 'plants/plant_species.dart';
import 'scoring/tier.dart';

/// One inventory card's worth of plant entries — all sharing the same
/// species id (and therefore the same tier). Each card represents
/// "N copies of `<species name>`" — tap to start placing the oldest
/// unplaced one.
class InventoryPlantGroup {
  /// Species id from the catalog, OR a synthetic key like
  /// `'unknown:common'` (the tier name is appended) for entries persisted
  /// before species backfill ran (dev-only case).
  final String groupKey;

  /// Resolved species from the catalog. Null only for the synthetic
  /// `unknown:...` groups — callers should treat the group as tier-only.
  final PlantSpecies? species;

  /// Rarity tier — convenient for tier-colored placeholders and for the
  /// _enterPlacingMode signature (which still takes tier today).
  final QualityTier tier;

  final List<Entry> entries; // newest first
  final int placedCount;

  const InventoryPlantGroup({
    required this.groupKey,
    required this.species,
    required this.tier,
    required this.entries,
    required this.placedCount,
  });

  int get total => entries.length;

  bool get allPlaced => placedCount >= total;

  /// Species display name for the inventory card (e.g. "Common 1"). Falls
  /// back to the rarity word for synthetic groups.
  String get displayName =>
      species?.displayName ??
      'Unknown ${tierDisplayName(tier)}';

  /// The oldest entry not yet placed — used as the source when a card is
  /// tapped to enter placing mode.
  Entry? nextUnplaced(Set<String> placedIds) {
    Entry? oldest;
    for (final e in entries) {
      if (placedIds.contains(e.id)) continue;
      if (oldest == null || e.createdAt.isBefore(oldest.createdAt)) {
        oldest = e;
      }
    }
    return oldest;
  }
}

/// Groups entries one card per species. Newest entries within a group come
/// first. Groups are sorted by (tier rarity ascending, species displayName).
///
/// Entries whose `plantSpeciesId` is null (only possible in dev — production
/// rows are backfilled) fall into a synthetic `'unknown:<tier>'` group so
/// they're still visible.
List<InventoryPlantGroup> groupPlantsForInventory(
  List<Entry> entries,
  Set<String> placedEntryIds,
) {
  final byKey = <String, List<Entry>>{};
  for (final e in entries) {
    final key = e.plantSpeciesId ?? 'unknown:${e.qualityTier.name}';
    byKey.putIfAbsent(key, () => []).add(e);
  }

  final groups = <InventoryPlantGroup>[];
  byKey.forEach((key, list) {
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final placed = list.where((e) => placedEntryIds.contains(e.id)).length;
    final species = speciesById(key);
    final tier = species?.tier ?? list.first.qualityTier;
    groups.add(InventoryPlantGroup(
      groupKey: key,
      species: species,
      tier: tier,
      entries: list,
      placedCount: placed,
    ));
  });

  groups.sort((a, b) {
    final t = a.tier.index.compareTo(b.tier.index);
    if (t != 0) return t;
    return a.displayName.compareTo(b.displayName);
  });
  return groups;
}
