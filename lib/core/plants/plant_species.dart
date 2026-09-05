import 'package:flutter/painting.dart';

import '../../models/entry.dart';
import '../../widgets/common/tier_marker.dart';
import '../garden_footprint.dart';
import '../placed_species.dart';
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
/// species (e.g. a 2×2 tree) are scaled uniformly so their XZ AABB fits
/// `cellWidth × cellDepth` exactly; Y comes along proportionally — the
/// artist controls height by how tall they model the asset. Both fields
/// must be ≥ 1.
///
/// `displayScale` is a per-species multiplier applied on top of the
/// auto-fit XZ scale (final render scale = auto_fit_to_XZ × displayScale).
/// Default 1.0 — use values < 1 to shrink a model that looks oversized
/// next to its peers; > 1 to grow one that looks too small. Tune visually.
class PlantSpecies implements PlacedSpecies {
  @override
  final String id;
  final String displayName;
  final QualityTier tier;
  @override
  final String? modelPath;
  @override
  final int cellWidth;
  @override
  final int cellDepth;
  @override
  final double displayScale;

  const PlantSpecies({
    required this.id,
    required this.displayName,
    required this.tier,
    this.modelPath,
    this.cellWidth = 1,
    this.cellDepth = 1,
    this.displayScale = 1.0,
  })  : assert(cellWidth >= 1),
        assert(cellDepth >= 1),
        assert(displayScale > 0);
}

/// Cells (gx, gy) covered by [species] when placed with its min-corner anchor
/// at (`anchorX`, `anchorY`). Thin wrapper around [cellsCoveredBy] for
/// callers that already hold a [PlantSpecies].
Iterable<({int gx, int gy})> cellsCovered(
  int anchorX,
  int anchorY,
  PlantSpecies species,
) =>
    cellsCoveredBy(anchorX, anchorY, species.cellWidth, species.cellDepth);

/// The plant species catalog.
///
/// Tier pools: 11 common, 14 uncommon, 8 rare, 1 exotic (34 total).
/// Ids are stable string keys persisted to `entries.plant_species_id` — never
/// rename or delete an id once it has been rolled in production.
/// The id set must mirror exactly the TS catalog at
/// `supabase/functions/_shared/plants/plant_species.ts` — enforced by
/// `test/plants/catalog_parity_test.dart`.
///
/// `displayName` is independent of `id` and `modelPath` — edit labels freely
/// without touching asset files or the database.
final Map<String, PlantSpecies> kPlantSpecies = Map.unmodifiable(
  Map<String, PlantSpecies>.fromEntries([
    // ── Common (11) ──────────────────────────────────────────────────────────
    const MapEntry('common_aloe_vera',      PlantSpecies(id: 'common_aloe_vera',      displayName: 'Aloe Vera',      tier: QualityTier.common, modelPath: 'assets/models/plants/common/aloe_vera_stage_4.glb')),
    const MapEntry('common_bamboo',         PlantSpecies(id: 'common_bamboo',         displayName: 'Bamboo',         tier: QualityTier.common, modelPath: 'assets/models/plants/common/bamboo_stage_4.glb')),
    const MapEntry('common_bush_medium',    PlantSpecies(id: 'common_bush_medium',    displayName: 'Bush',           tier: QualityTier.common, modelPath: 'assets/models/plants/common/bush_medium_stage_4.glb')),
    const MapEntry('common_bush_medium_2',  PlantSpecies(id: 'common_bush_medium_2',  displayName: 'Leafy Bush',     tier: QualityTier.common, modelPath: 'assets/models/plants/common/bush_medium_2_stage_4.glb')),
    const MapEntry('common_fern',           PlantSpecies(id: 'common_fern',           displayName: 'Fern',           tier: QualityTier.common, modelPath: 'assets/models/plants/common/fern_stage_4.glb')),
    const MapEntry('common_poppie',         PlantSpecies(id: 'common_poppie',         displayName: 'Poppy',          tier: QualityTier.common, modelPath: 'assets/models/plants/common/poppie_flower_stage_4.glb', displayScale: 1.0 / 3.0)),
    const MapEntry('common_red_mushroom',   PlantSpecies(id: 'common_red_mushroom',   displayName: 'Red Mushroom',   tier: QualityTier.common, modelPath: 'assets/models/plants/common/red_mushroom_stage_4.glb')),
    const MapEntry('common_sunflower_big',  PlantSpecies(id: 'common_sunflower_big',  displayName: 'Tall Sunflower', tier: QualityTier.common, modelPath: 'assets/models/plants/common/sunflower_big_stage_4.glb')),
    const MapEntry('common_sunflower_small',PlantSpecies(id: 'common_sunflower_small',displayName: 'Sunflower',      tier: QualityTier.common, modelPath: 'assets/models/plants/common/sunflower_small_stage_4.glb')),
    const MapEntry('common_totora',         PlantSpecies(id: 'common_totora',         displayName: 'Totora Reed',    tier: QualityTier.common, modelPath: 'assets/models/plants/common/totora_stage_4.glb')),
    const MapEntry('common_wheat_cluster',  PlantSpecies(id: 'common_wheat_cluster',  displayName: 'Wheat Cluster',  tier: QualityTier.common, modelPath: 'assets/models/plants/common/wheat_cluster_stage_4.glb')),
    // ── Uncommon (14) ────────────────────────────────────────────────────────
    const MapEntry('uncommon_bluebells',          PlantSpecies(id: 'uncommon_bluebells',          displayName: 'Bluebells',          tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/bluebells_flower_stage_4.glb')),
    const MapEntry('uncommon_lavender',           PlantSpecies(id: 'uncommon_lavender',           displayName: 'Lavender',           tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/lavender_flower_stage_4.glb', displayScale: 1.0 / 3.0)),
    const MapEntry('uncommon_lily_of_the_valley', PlantSpecies(id: 'uncommon_lily_of_the_valley', displayName: 'Lily of the Valley', tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/lily_of_the_valley_stage_4.glb')),
    const MapEntry('uncommon_orange_tulip',       PlantSpecies(id: 'uncommon_orange_tulip',       displayName: 'Orange Tulip',       tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/orange_tulip_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_pink_daisie',        PlantSpecies(id: 'uncommon_pink_daisie',        displayName: 'Pink Daisy',         tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/pink_daisie_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_pink_tulip',         PlantSpecies(id: 'uncommon_pink_tulip',         displayName: 'Pink Tulip',         tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/pink_tulip_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_purple_daisie',      PlantSpecies(id: 'uncommon_purple_daisie',      displayName: 'Purple Daisy',       tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/purple_daisie_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_red_tulip',          PlantSpecies(id: 'uncommon_red_tulip',          displayName: 'Red Tulip',          tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/red_tulip_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_small_cactus',       PlantSpecies(id: 'uncommon_small_cactus',       displayName: 'Small Cactus',       tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/small_cactus_stage_4.glb')),
    const MapEntry('uncommon_tall_cactus',        PlantSpecies(id: 'uncommon_tall_cactus',        displayName: 'Tall Cactus',        tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/tall_cactus_stage_4.glb')),
    const MapEntry('uncommon_white_daisie',       PlantSpecies(id: 'uncommon_white_daisie',       displayName: 'White Daisy',        tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/white_daisie_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_yellow_daisie',      PlantSpecies(id: 'uncommon_yellow_daisie',      displayName: 'Yellow Daisy',       tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/yellow_daisie_flower_stage_4.glb', displayScale: 0.5)),
    const MapEntry('uncommon_yellow_mushroom',    PlantSpecies(id: 'uncommon_yellow_mushroom',    displayName: 'Yellow Mushroom',    tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/yellow_mushroom_stage_4.glb')),
    const MapEntry('uncommon_yellow_tulip',       PlantSpecies(id: 'uncommon_yellow_tulip',       displayName: 'Yellow Tulip',       tier: QualityTier.uncommon, modelPath: 'assets/models/plants/uncommon/yellow_tulip_flower_stage_4.glb', displayScale: 0.5)),
    // ── Rare (8) ─────────────────────────────────────────────────────────────
    const MapEntry('rare_lily',       PlantSpecies(id: 'rare_lily',       displayName: 'Lily',       tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/lily_flower_stage_4.glb', displayScale: 0.75)),
    const MapEntry('rare_maple_tree', PlantSpecies(id: 'rare_maple_tree', displayName: 'Maple Tree', tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/maple_tree_stage_4.glb', cellWidth: 2, cellDepth: 2, displayScale: 2.0)),
    const MapEntry('rare_oak_tree',   PlantSpecies(id: 'rare_oak_tree',   displayName: 'Oak Tree',   tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/oak_tree_stage_4.glb',   cellWidth: 2, cellDepth: 2, displayScale: 2.0)),
    const MapEntry('rare_palm_tree',  PlantSpecies(id: 'rare_palm_tree',  displayName: 'Palm Tree',  tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/palm_tree_stage_4.glb',  cellWidth: 2, cellDepth: 2, displayScale: 1.4)),
    const MapEntry('rare_pine_tree',  PlantSpecies(id: 'rare_pine_tree',  displayName: 'Pine Tree',  tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/pine_tree_stage_4.glb',  cellWidth: 2, cellDepth: 2, displayScale: 1.4)),
    const MapEntry('rare_rose_pink',  PlantSpecies(id: 'rare_rose_pink',  displayName: 'Pink Rose',  tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/rose_flower_pink_stage_4.glb', displayScale: 0.5)),
    const MapEntry('rare_rose_red',   PlantSpecies(id: 'rare_rose_red',   displayName: 'Red Rose',   tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/rose_flower_red_stage_4.glb', displayScale: 0.5)),
    const MapEntry('rare_rose_white', PlantSpecies(id: 'rare_rose_white', displayName: 'White Rose', tier: QualityTier.rare, modelPath: 'assets/models/plants/rare/rose_flower_white_stage_4.glb', displayScale: 0.5)),
    // ── Exotic (1) ───────────────────────────────────────────────────────────
    const MapEntry('exotic_purple_mushroom', PlantSpecies(id: 'exotic_purple_mushroom', displayName: 'Purple Mushroom', tier: QualityTier.exotic, modelPath: 'assets/models/plants/exotic/purple_mushroom_stage_4.glb')),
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
