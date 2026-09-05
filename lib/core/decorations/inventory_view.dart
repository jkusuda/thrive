import '../../models/decoration_item.dart';
import 'decoration_species.dart';

/// One row in the decoration inventory panel — a species plus the user's
/// unplaced copies of it. Multiple bought copies of the same species
/// collapse into a single card with a `×N` badge; placing pops the oldest
/// unplaced copy off the stack (FIFO).
class InventoryDecorationGroup {
  final DecorationSpecies species;
  final List<DecorationItem> unplaced;

  const InventoryDecorationGroup({
    required this.species,
    required this.unplaced,
  });

  int get count => unplaced.length;

  /// Oldest unplaced copy — the one that gets placed next when the user
  /// long-presses this card.
  DecorationItem get next => unplaced.first;
}

/// Build the inventory view from the user's owned decorations. Only
/// unplaced items appear; items whose species id has been removed from the
/// catalog are skipped (defensive — shouldn't happen in production).
List<InventoryDecorationGroup> groupDecorationsForInventory(
  Iterable<DecorationItem> items,
) {
  final bySpecies = <String, List<DecorationItem>>{};
  for (final item in items.where((d) => !d.isPlaced)) {
    bySpecies.putIfAbsent(item.speciesId, () => <DecorationItem>[]).add(item);
  }
  final groups = <InventoryDecorationGroup>[];
  for (final entry in bySpecies.entries) {
    final species = decorationSpeciesById(entry.key);
    if (species == null) continue;
    final sorted = [...entry.value]
      ..sort((a, b) => a.acquiredAt.compareTo(b.acquiredAt));
    groups.add(InventoryDecorationGroup(species: species, unplaced: sorted));
  }
  groups.sort((a, b) => a.species.displayName.compareTo(b.species.displayName));
  return groups;
}
