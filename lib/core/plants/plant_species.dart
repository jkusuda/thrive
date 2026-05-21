import 'package:flutter/painting.dart';

import '../../models/entry.dart';
import '../../widgets/common/tier_marker.dart';
import '../scoring/tier.dart';

/// A single plant species in the catalog.
///
/// `id` is the stable string persisted to `entries.plant_species_id` — never
/// rename one in place; if a species is retired, leave it in the catalog and
/// only stop assigning it to new entries.
///
/// `modelPath` is the `assets/models/...` path to a `.glb` for the in-grid
/// 3D render. When null, the grid renders a tier-colored fallback cube.
///
/// `cellWidth` and `cellDepth` declare the species' footprint on the garden
/// grid in cells (along X and Z respectively). Default 1×1. Multi-cell
/// species (e.g. a 4×4 tree) are scaled uniformly so their XZ AABB fits
/// `cellWidth × cellDepth` exactly; Y comes along proportionally — the
/// artist controls height by how tall they model the asset. Both fields
/// must be ≥ 1.
class PlantSpecies {
  final String id;
  final String displayName;
  final QualityTier tier;
  final String? modelPath;
  final int cellWidth;
  final int cellDepth;

  const PlantSpecies({
    required this.id,
    required this.displayName,
    required this.tier,
    this.modelPath,
    this.cellWidth = 1,
    this.cellDepth = 1,
  })  : assert(cellWidth >= 1),
        assert(cellDepth >= 1);
}

/// Cells (gx, gy) covered by [species] when placed with its min-corner anchor
/// at (`anchorX`, `anchorY`). A 1×1 species returns a single cell equal to
/// the anchor; a 4×4 tree at (2,2) returns the 16-cell square from (2,2) to
/// (5,5).
Iterable<({int gx, int gy})> cellsCovered(
  int anchorX,
  int anchorY,
  PlantSpecies species,
) sync* {
  for (int dx = 0; dx < species.cellWidth; dx++) {
    for (int dy = 0; dy < species.cellDepth; dy++) {
      yield (gx: anchorX + dx, gy: anchorY + dy);
    }
  }
}

/// Helper: generates `(prefix_01, "Prefix 1"), … (prefix_NN, "Prefix N")`
/// catalog entries for a tier. Used only to keep the const map below readable
/// while every species is a placeholder. Real species names will replace
/// these inline as authoring lands; the helper can stay for future bulk seeds.
List<MapEntry<String, PlantSpecies>> _placeholderRange({
  required String prefix,
  required String labelPrefix,
  required QualityTier tier,
  required int count,
}) {
  return List.generate(count, (i) {
    final n = i + 1;
    final two = n.toString().padLeft(2, '0');
    final id = '${prefix}_$two';
    return MapEntry(
      id,
      PlantSpecies(
        id: id,
        displayName: '$labelPrefix $n',
        tier: tier,
      ),
    );
  });
}

/// The plant species catalog.
///
/// Sizes (locked by the Phase 2 plan): 20 common, 20 uncommon, 10 rare, 5
/// exotic. Ids are stable and must mirror exactly the TS catalog at
/// `supabase/functions/_shared/plants/plant_species.ts` — enforced by
/// `test/plants/catalog_parity_test.dart`. Named species (the ones with
/// authored `.glb` models) replace placeholders from the front, so the
/// common pool stays at 20 total even as real assets land.
final Map<String, PlantSpecies> kPlantSpecies = Map.unmodifiable(
  Map<String, PlantSpecies>.fromEntries([
    const MapEntry(
      'common_dandelion',
      PlantSpecies(
        id: 'common_dandelion',
        displayName: 'Dandelion',
        tier: QualityTier.common,
        modelPath: 'assets/models/plants/dandelion_stage_4.glb',
      ),
    ),
    const MapEntry(
      'common_mushroom',
      PlantSpecies(
        id: 'common_mushroom',
        displayName: 'Mushroom',
        tier: QualityTier.common,
        modelPath: 'assets/models/plants/mushroom_stage_4.glb',
      ),
    ),
    ..._placeholderRange(
      prefix: 'common',
      labelPrefix: 'Common',
      tier: QualityTier.common,
      count: 18,
    ),
    ..._placeholderRange(
      prefix: 'uncommon',
      labelPrefix: 'Uncommon',
      tier: QualityTier.uncommon,
      count: 20,
    ),
    ..._placeholderRange(
      prefix: 'rare',
      labelPrefix: 'Rare',
      tier: QualityTier.rare,
      count: 10,
    ),
    ..._placeholderRange(
      prefix: 'exotic',
      labelPrefix: 'Exotic',
      tier: QualityTier.exotic,
      count: 5,
    ),
  ]),
);

/// All species belonging to [t], in catalog order.
Iterable<PlantSpecies> speciesForTier(QualityTier t) =>
    kPlantSpecies.values.where((s) => s.tier == t);

/// Looks up a species by id. Returns null for unknown ids (including null
/// input) so callers can fall back gracefully — see [colorForEntry].
PlantSpecies? speciesById(String? id) =>
    id == null ? null : kPlantSpecies[id];

/// Fallback color for the colored-cube placeholder when a species lacks an
/// authored `.glb` model. Authored species render their model in the grid;
/// unauthored ones still fall through to this tier-derived color so the
/// scene stays populated as the catalog fills out.
Color colorForEntry(Entry e) {
  return tierMarkerColor(e.qualityTier);
}
