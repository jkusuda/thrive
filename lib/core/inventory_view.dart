import '../models/entry.dart';
import '../widgets/plant.dart';
import 'scoring/tier.dart';

class InventoryPlantGroup {
  final PlantKind kind;
  final QualityTier tier;
  final List<Entry> entries; // newest first
  final int placedCount;

  const InventoryPlantGroup({
    required this.kind,
    required this.tier,
    required this.entries,
    required this.placedCount,
  });

  int get total => entries.length;

  bool get allPlaced => placedCount >= total;

  /// Tier-based name shown on the inventory card.
  String get displayName => switch (tier) {
        QualityTier.sprout => 'sprout',
        QualityTier.common => 'bush',
        QualityTier.notable => 'flower',
        QualityTier.rare => 'tree',
      };

  /// The oldest entry not yet placed — used as the source when a card is
  /// dragged onto the grid.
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

/// Groups entries by their tier-derived [PlantKind]. Newest entries first
/// within each group. Groups are returned in tier order (sprout → rare).
List<InventoryPlantGroup> groupPlantsForInventory(
  List<Entry> entries,
  Set<String> placedEntryIds,
) {
  final byTier = <QualityTier, List<Entry>>{};
  for (final e in entries) {
    byTier.putIfAbsent(e.qualityTier, () => []).add(e);
  }
  final groups = <InventoryPlantGroup>[];
  for (final tier in QualityTier.values) {
    final list = byTier[tier];
    if (list == null || list.isEmpty) continue;
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final placed = list.where((e) => placedEntryIds.contains(e.id)).length;
    groups.add(InventoryPlantGroup(
      kind: tierToPlantKind(tier),
      tier: tier,
      entries: list,
      placedCount: placed,
    ));
  }
  return groups;
}
