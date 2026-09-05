import '../placed_species.dart';
import 'decoration_credits.dart';

/// A single decoration species in the shop catalog.
///
/// Mirrors [PlantSpecies] in shape (id / modelPath / cellWidth / cellDepth /
/// displayScale) plus shop-only metadata (price, tagline). Unlike plants,
/// decorations are never picked server-side — the client passes the id into
/// the `buy_decoration` RPC, which atomically deducts seeds and inserts a
/// new owned row in `user_decorations` (inventory state).
class DecorationSpecies implements PlacedSpecies {
  @override
  final String id;
  final String displayName;
  @override
  final String modelPath;
  @override
  final int cellWidth;
  @override
  final int cellDepth;
  @override
  final double displayScale;

  /// Price in seeds. Charged atomically at place time by the RPC.
  final int priceSeeds;

  /// Short two-line tagline shown on shop tiles and the spotlight carousel.
  final String tagline;

  /// Id of the asset's author in [kDecorationCredits], or null when the asset
  /// has no recorded attribution. Resolve to a display string via [creditName].
  final String? creditId;

  const DecorationSpecies({
    required this.id,
    required this.displayName,
    required this.modelPath,
    required this.priceSeeds,
    required this.tagline,
    this.creditId,
    this.cellWidth = 1,
    this.cellDepth = 1,
    this.displayScale = 1.0,
  })  : assert(cellWidth >= 1),
        assert(cellDepth >= 1),
        assert(displayScale > 0),
        assert(priceSeeds >= 0);

  /// Display string for this asset's author, or null when unattributed.
  String? get creditName => decorationCreditName(creditId);
}

/// Default price for `_decor` entries that don't pass `priceSeeds`. Every
/// shipping decoration overrides this — the constant exists so new entries
/// added without a price are obviously broken (free) rather than silently
/// inheriting some other species' price.
const int kDecorPlaceholderPrice = 0;

/// Uniform placeholder tagline for the bulk-imported decoration catalog.
const String kDecorPlaceholderTagline = 'A little something\nfor the garden';

/// Builds a catalog entry, defaulting price and tagline to the bulk-import
/// placeholders ([kDecorPlaceholderPrice] / [kDecorPlaceholderTagline]) and
/// footprint/scale to 1×1×1.0. Pass overrides only for the curated rock/wood
/// set and for the few imported models that visibly need a larger footprint.
MapEntry<String, DecorationSpecies> _decor(
  String id,
  String displayName,
  String modelPath, {
  String? creditId,
  int priceSeeds = kDecorPlaceholderPrice,
  String tagline = kDecorPlaceholderTagline,
  int cellWidth = 1,
  int cellDepth = 1,
  double displayScale = 1.0,
}) =>
    MapEntry(
      id,
      DecorationSpecies(
        id: id,
        displayName: displayName,
        modelPath: modelPath,
        creditId: creditId,
        priceSeeds: priceSeeds,
        tagline: tagline,
        cellWidth: cellWidth,
        cellDepth: cellDepth,
        displayScale: displayScale,
      ),
    );

/// The decoration catalog. Ids are stable string keys persisted to
/// `garden_placements.species_id` — never rename one once it has shipped.
///
/// `creditId` references the author registry in `decoration_credits.dart`. The
/// curated rocks/wood set predates the bulk import and is unattributed (null);
/// every imported model carries its source-folder credit. Bulk imports use a
/// placeholder price and tagline — tune them (and footprints/scale) per the
/// import plan's follow-up.
final Map<String, DecorationSpecies> kDecorationSpecies = Map.unmodifiable(
  Map<String, DecorationSpecies>.fromEntries([
    // ── Rocks (curated) ──────────────────────────────────────────────────────
    _decor('decor_rock_small', 'Small Rock', 'assets/models/decor/rocks/rock_small.glb', priceSeeds: 100, tagline: 'A quiet pebble for\nthe garden edge', displayScale: 0.6),
    _decor('decor_rock_medium', 'Medium Rock', 'assets/models/decor/rocks/rock_medium.glb', priceSeeds: 150, tagline: 'Sturdy stone for\nlittle corners'),
    _decor('decor_rock_large', 'Large Rock', 'assets/models/decor/rocks/rock_large.glb', priceSeeds: 350, tagline: 'A proper boulder for\nbig garden moments', cellWidth: 2, cellDepth: 2, displayScale: 1),
    _decor('decor_mossy_rock_big', 'Big Mossy Rock', 'assets/models/decor/rocks/mossy_rock_big.glb', priceSeeds: 450, tagline: 'Velvet-soft moss on\nancient stone', cellWidth: 2, cellDepth: 2, displayScale: 1.3),
    _decor('decor_mossy_rock_large', 'Large Mossy Rock', 'assets/models/decor/rocks/mossy_rock_large.glb', priceSeeds: 400, tagline: 'Weathered and green,\na quiet anchor', cellWidth: 2, cellDepth: 2, displayScale: 1.4),
    _decor('decor_small_rocks_patch', 'Pebble Patch', 'assets/models/decor/rocks/small_rocks_patch.glb', priceSeeds: 100, tagline: 'A scattered cluster\nof little stones'),
    // ── Wood (curated + Max Parata) ──────────────────────────────────────────
    _decor('decor_stump', 'Tree Stump', 'assets/models/decor/wood/stump.glb', priceSeeds: 200, tagline: 'A place to perch\nbetween thoughts'),
    _decor('decor_stump_mossy', 'Mossy Stump', 'assets/models/decor/wood/stump_mossy.glb', priceSeeds: 280, tagline: 'A soft green throne\nfor woodland naps'),
    _decor('decor_fallen_log', 'Fallen Log', 'assets/models/decor/wood/fallen_log.glb', priceSeeds: 400, tagline: 'A long bench of\nweathered wood', cellWidth: 2, cellDepth: 1),
    _decor('decor_fallen_mossy_log', 'Mossy Fallen Log', 'assets/models/decor/wood/fallen_mossy_log.glb', priceSeeds: 500, tagline: 'Time-softened bark\nblanketed in moss', cellWidth: 2, cellDepth: 1),
    _decor('decor_logs_pile', 'Log Pile', 'assets/models/decor/wood/logs_pile.glb', priceSeeds: 250, tagline: 'Stacked and seasoned\nfor cozy corners', creditId: 'max_parata'),
    // ── Foliage (egg_n_cheese) ───────────────────────────────────────────────
    _decor('decor_bush_small', 'Small Bush', 'assets/models/decor/foliage/bush_small.glb', priceSeeds: 150, tagline: 'A tiny tuft of green\nbetween the stones', displayScale: 0.8, creditId: 'egg_n_cheese'),
    _decor('decor_bush_medium', 'Medium Bush', 'assets/models/decor/foliage/bush_medium.glb', priceSeeds: 250, tagline: 'Round and leafy,\nquietly thriving', creditId: 'egg_n_cheese'),
    _decor('decor_bush_big', 'Big Bush', 'assets/models/decor/foliage/bush_big.glb', priceSeeds: 700, tagline: 'A full hedge mound\nthat anchors a corner', cellWidth: 2, cellDepth: 2, creditId: 'egg_n_cheese'),
    _decor('decor_flowers_1', 'Flower Patch', 'assets/models/decor/foliage/flowers_1.glb', priceSeeds: 200, tagline: 'A bright little patch\nof everyday bloom', creditId: 'egg_n_cheese'),
    _decor('decor_flowers_2', 'Wildflowers', 'assets/models/decor/foliage/flowers_2.glb', priceSeeds: 250, tagline: 'Wildflowers tilting\ntoward the sun', creditId: 'egg_n_cheese'),
    _decor('decor_tree', 'Decorative Tree', 'assets/models/decor/foliage/tree.glb', priceSeeds: 1500, tagline: 'A leafy companion\nfor the long seasons', displayScale: 3, creditId: 'egg_n_cheese'),
    // ── Hedges (egg_n_cheese) ────────────────────────────────────────────────
    _decor('decor_hedge_short_corner_1', 'Short Hedge Corner', 'assets/models/decor/hedges/hedge_short_corner_1.glb', priceSeeds: 130, tagline: 'A neat green corner\nfor little borders', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_short_corner_2', 'Short Hedge Corner II', 'assets/models/decor/hedges/hedge_short_corner_2.glb', priceSeeds: 130, tagline: 'A second corner cut\nto vary the line', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_short_corner_3', 'Short Hedge Corner III', 'assets/models/decor/hedges/hedge_short_corner_3.glb', priceSeeds: 130, tagline: 'A third corner shape\nfor playful borders', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_short_edge_1', 'Short Hedge Edge', 'assets/models/decor/hedges/hedge_short_edge_1.glb', priceSeeds: 120, tagline: 'A short hedge length\nfor edging paths', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_short_end', 'Short Hedge End', 'assets/models/decor/hedges/hedge_short_end.glb', priceSeeds: 110, tagline: 'A tidy cap to close\na hedge line', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_tall_corner_1', 'Tall Hedge Corner', 'assets/models/decor/hedges/hedge_tall_corner_1.glb', priceSeeds: 220, tagline: 'A tall green corner\nfor proper privacy', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_tall_corner_2', 'Tall Hedge Corner II', 'assets/models/decor/hedges/hedge_tall_corner_2.glb', priceSeeds: 220, tagline: 'Another tall corner\nto mix the silhouette', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_tall_corner_3', 'Tall Hedge Corner III', 'assets/models/decor/hedges/hedge_tall_corner_3.glb', priceSeeds: 220, tagline: 'A third tall corner\nfor varied borders', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_tall_edge_1', 'Tall Hedge Edge', 'assets/models/decor/hedges/hedge_tall_edge_1.glb', priceSeeds: 200, tagline: 'A tall hedge length\nfor real boundary', creditId: 'egg_n_cheese'),
    _decor('decor_hedge_tall_end', 'Tall Hedge End', 'assets/models/decor/hedges/hedge_tall_end.glb', priceSeeds: 180, tagline: 'A clean finish\nfor tall hedge runs', creditId: 'egg_n_cheese'),
    // ── Fences (egg_n_cheese · vedia_games · tangledhub) ─────────────────────
    _decor('decor_park_fence_corner', 'Park Fence Corner', 'assets/models/decor/fences/park_fence_corner.glb', priceSeeds: 150, tagline: 'Wrought iron turn\nfor a stately border', displayScale: 0.8, creditId: 'egg_n_cheese'),
    _decor('decor_park_fence_edge', 'Park Fence Edge', 'assets/models/decor/fences/park_fence_edge.glb', priceSeeds: 130, tagline: 'A length of fence\nfor neat boundaries', displayScale: 1.1, creditId: 'egg_n_cheese'),
    _decor('decor_park_fence_end', 'Park Fence End', 'assets/models/decor/fences/park_fence_end.glb', priceSeeds: 120, tagline: 'Closes a fence run\nwith a tidy cap', displayScale: 1.1, creditId: 'egg_n_cheese'),
    _decor('decor_park_fence_pillar', 'Park Fence Pillar', 'assets/models/decor/fences/park_fence_pillar.glb', priceSeeds: 180, tagline: 'An anchoring post\nfor longer fences', displayScale: 0.6, creditId: 'egg_n_cheese'),
    // Rustic fence set hidden — revisit when we have a matching cottage theme.
    // _decor('decor_rustic_fence_corner', 'Rustic Fence Corner', 'assets/models/decor/fences/rustic_fence_corner.glb', priceSeeds: 160, tagline: 'Hand-hewn wood\nbends the boundary', creditId: 'vedia_games'),
    // _decor('decor_rustic_fence_middle', 'Rustic Fence', 'assets/models/decor/fences/rustic_fence_middle.glb', priceSeeds: 130, tagline: 'Weathered planks\nin a homey row', creditId: 'vedia_games'),
    // _decor('decor_rustic_fence_part_1', 'Rustic Fence Panel', 'assets/models/decor/fences/rustic_fence_part_1.glb', priceSeeds: 140, tagline: 'A rough fence panel\nwith country charm', creditId: 'vedia_games'),
    // _decor('decor_rustic_fence_part_2', 'Rustic Fence Panel II', 'assets/models/decor/fences/rustic_fence_part_2.glb', priceSeeds: 140, tagline: 'Another rustic panel\nfor mixing it up', creditId: 'vedia_games'),
    // _decor('decor_rustic_fence_pole', 'Rustic Fence Pole', 'assets/models/decor/fences/rustic_fence_pole.glb', priceSeeds: 100, tagline: 'A single rough post\nto break up a run', creditId: 'vedia_games'),
    _decor('decor_fancy_gate', 'Fancy Gate', 'assets/models/decor/fences/fancy_gate.glb', priceSeeds: 1200, tagline: 'A grand entrance\nfor the proudest gardens', creditId: 'tangledhub'),
    // ── Furniture (egg_n_cheese) ─────────────────────────────────────────────
    _decor('decor_bench_metal_1', 'Metal Bench', 'assets/models/decor/furniture/bench_metal_1.glb', priceSeeds: 650, tagline: 'Cast iron and slats —\na cool place to sit', cellWidth: 2, cellDepth: 1, creditId: 'egg_n_cheese'),
    _decor('decor_bench_metal_2', 'Metal Bench II', 'assets/models/decor/furniture/bench_metal_2.glb', priceSeeds: 700, tagline: 'A second metal bench\nfor longer chats', cellWidth: 2, cellDepth: 1, creditId: 'egg_n_cheese'),
    _decor('decor_bench_wood_1', 'Wooden Bench', 'assets/models/decor/furniture/bench_wood_1.glb', priceSeeds: 550, tagline: 'A simple wooden bench\nworn smooth by years', cellWidth: 2, cellDepth: 1, creditId: 'egg_n_cheese'),
    _decor('decor_bench_wood_2', 'Wooden Bench II', 'assets/models/decor/furniture/bench_wood_2.glb', priceSeeds: 600, tagline: 'Another wooden seat\nfor the quiet hours', cellWidth: 2, cellDepth: 1, creditId: 'egg_n_cheese'),
    _decor('decor_bin', 'Trash Bin', 'assets/models/decor/furniture/bin.glb', priceSeeds: 150, tagline: 'Just a little bin\nfor garden tidiness', creditId: 'egg_n_cheese'),
    // ── Picnic (egg_n_cheese) ────────────────────────────────────────────────
    _decor('decor_basket', 'Picnic Basket', 'assets/models/decor/picnic/basket.glb', priceSeeds: 300, tagline: 'A wicker basket\nwaiting for snacks', creditId: 'egg_n_cheese'),
    _decor('decor_drink', 'Drink', 'assets/models/decor/picnic/drink.glb', priceSeeds: 100, tagline: 'A cold drink set down\nin the soft grass', displayScale: 0.25, creditId: 'egg_n_cheese'),
    _decor('decor_food_hotdog', 'Hotdog', 'assets/models/decor/picnic/food_hotdog.glb', priceSeeds: 120, tagline: 'A hotdog snack\nstraight off the grill', displayScale: 0.3, creditId: 'egg_n_cheese'),
    _decor('decor_food_steak', 'Grilled Steak', 'assets/models/decor/picnic/food_steak.glb', priceSeeds: 180, tagline: 'A sizzling cut,\nbrowned and ready', displayScale: 0.3, creditId: 'egg_n_cheese'),
    _decor('decor_grill', 'BBQ Grill', 'assets/models/decor/picnic/grill.glb', priceSeeds: 800, tagline: 'A summer grill\nfor backyard feasts', creditId: 'egg_n_cheese'),
    _decor('decor_plate_1', 'Plate', 'assets/models/decor/picnic/plate_1.glb', priceSeeds: 100, tagline: 'A simple plate\nfor lazy lunches', displayScale: 0.5, creditId: 'egg_n_cheese'),
    _decor('decor_plate_2', 'Plate II', 'assets/models/decor/picnic/plate_2.glb', priceSeeds: 100, tagline: 'Another little plate\nfor sharing snacks', displayScale: 0.5, creditId: 'egg_n_cheese'),
    _decor('decor_table', 'Picnic Table', 'assets/models/decor/picnic/table.glb', priceSeeds: 1600, tagline: 'A long picnic table\nfor warm afternoons', displayScale: 1.3, cellWidth: 3, cellDepth: 2, creditId: 'egg_n_cheese'),
    // ── Lighting (egg_n_cheese · vedia_games · tangledhub) ───────────────────
    _decor('decor_park_lamp_short', 'Short Park Lamp', 'assets/models/decor/lighting/park_lamp_short.glb', priceSeeds: 350, tagline: 'A low lantern glow\nfor cozy paths', displayScale: 0.5, creditId: 'egg_n_cheese'),
    _decor('decor_park_lamp_average', 'Park Lamp', 'assets/models/decor/lighting/park_lamp_average.glb', priceSeeds: 500, tagline: 'A steady warm light\nfor evening strolls', displayScale: 0.8, creditId: 'egg_n_cheese'),
    _decor('decor_park_lamp_tall', 'Tall Park Lamp', 'assets/models/decor/lighting/park_lamp_tall.glb', priceSeeds: 650, tagline: 'A tall park lantern\nfor wide-open spaces', displayScale: 0.5, creditId: 'egg_n_cheese'),
    // Lamppost hidden — overlaps the park lamp set, revisit if we add a town theme.
    // _decor('decor_lamppost', 'Lamppost', 'assets/models/decor/lighting/lamppost.glb', priceSeeds: 550, tagline: 'A classic lamppost\nfor old-town corners', creditId: 'vedia_games'),
    _decor('decor_light_pole', 'Light Pole', 'assets/models/decor/lighting/light_pole.glb', priceSeeds: 500, tagline: 'A simple light pole\nfor open garden paths', creditId: 'tangledhub'),
    // ── Playground (egg_n_cheese) ────────────────────────────────────────────
    _decor('decor_slide', 'Slide', 'assets/models/decor/playground/slide.glb', priceSeeds: 1200, tagline: 'A bright little slide\nfor garden joy', cellWidth: 1, cellDepth: 2, creditId: 'egg_n_cheese'),
    _decor('decor_slide_swing', 'Slide & Swing', 'assets/models/decor/playground/slide_swing.glb', priceSeeds: 3500, tagline: 'A whole play set —\nslide, swing, and giggles', cellWidth: 3, cellDepth: 2, creditId: 'egg_n_cheese'),
    _decor('decor_swing_1', 'Swing Set', 'assets/models/decor/playground/swing_1.glb', priceSeeds: 1400, tagline: 'Two swings waiting\nfor a breezy afternoon', cellWidth: 1, cellDepth: 2, creditId: 'egg_n_cheese'),
    _decor('decor_swing_2', 'Swing Set II', 'assets/models/decor/playground/swing_2.glb', priceSeeds: 1400, tagline: 'Another swing set\nfor double the fun', cellWidth: 1, cellDepth: 2, creditId: 'egg_n_cheese'),
    // ── Props (vedia_games · max_parata · uncredited) ────────────────────────
    // Campfire and chests hidden — bring back if/when we lean into a survival/loot theme.
    // _decor('decor_campfire', 'Campfire', 'assets/models/decor/props/campfire.glb', priceSeeds: 800, tagline: 'Crackling flames\nfor cool evenings', creditId: 'vedia_games'),
    // _decor('decor_chest_brown', 'Wooden Chest', 'assets/models/decor/props/chest_brown.glb', priceSeeds: 600, tagline: 'A wooden chest hiding\nwhatever you imagine', creditId: 'vedia_games'),
    // _decor('decor_chest_skeleton', 'Skeleton Chest', 'assets/models/decor/props/chest_skeleton.glb', priceSeeds: 1200, tagline: 'A bony chest\nwith secrets inside', creditId: 'vedia_games'),
    _decor('decor_trolley', 'Trolley', 'assets/models/decor/props/trolley.glb', priceSeeds: 1800, tagline: 'A garden cart for\nhauling little dreams', cellWidth: 2, cellDepth: 3, creditId: 'max_parata'),
    _decor('decor_question_block', 'Lucky Block', 'assets/models/decor/props/question_block.glb', priceSeeds: 2500, tagline: 'A mystery block\nwith pixel-perfect charm'),
    // ── Structures (tangledhub) ──────────────────────────────────────────────
    _decor('decor_birdhouse_1', 'Birdhouse', 'assets/models/decor/structures/birdhouse_1.glb', priceSeeds: 400, tagline: 'A tiny home\nfor singing visitors', displayScale: 0.8, creditId: 'tangledhub'),
    _decor('decor_birdhouse_2', 'Birdhouse II', 'assets/models/decor/structures/birdhouse_2.glb', priceSeeds: 450, tagline: 'Another little perch\nfor feathered friends', displayScale: 0.8, creditId: 'tangledhub'),
    _decor('decor_birdhouse_3', 'Birdhouse III', 'assets/models/decor/structures/birdhouse_3.glb', priceSeeds: 500, tagline: 'A painted birdhouse\nwith a sweet roof', displayScale: 0.8, creditId: 'tangledhub'),
    _decor('decor_birdhouse_4', 'Birdhouse IV', 'assets/models/decor/structures/birdhouse_4.glb', priceSeeds: 550, tagline: 'A fanciful house\nfor songbird guests', displayScale: 0.8, creditId: 'tangledhub'),
    _decor('decor_doghouse_1', 'Doghouse', 'assets/models/decor/structures/doghouse_1.glb', priceSeeds: 800, tagline: 'A cozy doghouse\nfor a loyal nap', creditId: 'tangledhub'),
    _decor('decor_doghouse_2', 'Doghouse II', 'assets/models/decor/structures/doghouse_2.glb', priceSeeds: 850, tagline: 'Another doghouse\nfor a second pup', creditId: 'tangledhub'),
    _decor('decor_fountain', 'Fountain', 'assets/models/decor/structures/fountain.glb', priceSeeds: 8500, tagline: 'A grand centerpiece —\nthe heart of the garden', cellWidth: 3, cellDepth: 3, creditId: 'tangledhub'),
    _decor('decor_pillar', 'Pillar', 'assets/models/decor/structures/pillar.glb', priceSeeds: 500, tagline: 'A stately column\nfor classic gardens', creditId: 'tangledhub'),
    _decor('decor_statue_1', 'Statue', 'assets/models/decor/structures/statue_1.glb', priceSeeds: 2500, tagline: 'A carved figure\nwatching over the green', creditId: 'tangledhub'),
    _decor('decor_statue_2', 'Statue II', 'assets/models/decor/structures/statue_2.glb', priceSeeds: 3000, tagline: 'A grander statue\nfor lasting presence', creditId: 'tangledhub'),
    // ── Food (uncredited) ────────────────────────────────────────────────────
    _decor('decor_apple', 'Big Red Apple', 'assets/models/decor/food/apple.glb', priceSeeds: 250, tagline: 'An impossibly big\napple to admire'),
    _decor('decor_pineapple', 'Giant Pineapple', 'assets/models/decor/food/pineapple.glb', priceSeeds: 300, tagline: 'A giant pineapple\nfor sunny corners'),
    _decor('decor_pumpkin', 'Pumpkin', 'assets/models/decor/food/pumpkin.glb', priceSeeds: 200, tagline: 'A round orange gourd\nfor harvest charm'),
    _decor('decor_watermelon', 'Watermelon', 'assets/models/decor/food/watermelon.glb', priceSeeds: 250, tagline: 'A plump watermelon\nfor lazy summers'),
    // ── Spooky (max_parata) ──────────────────────────────────────────────────
    _decor('decor_ghost', 'Ghost', 'assets/models/decor/spooky/ghost.glb', priceSeeds: 1500, tagline: 'A friendly haunt\nfor moonlit evenings', creditId: 'max_parata'),
    _decor('decor_dead_tree', 'Dead Tree', 'assets/models/decor/spooky/dead_tree.glb', priceSeeds: 2000, tagline: 'Bare branches reaching\ninto the dusk', displayScale: 1.3, cellWidth: 2, cellDepth: 2, creditId: 'max_parata'),
    _decor('decor_gravestone_1', 'Gravestone', 'assets/models/decor/spooky/gravestone_1.glb', priceSeeds: 300, tagline: 'A weathered marker\nfor a quiet corner', creditId: 'max_parata'),
    _decor('decor_gravestone_2', 'Gravestone II', 'assets/models/decor/spooky/gravestone_2.glb', priceSeeds: 350, tagline: 'Another mossy stone\nfor the spooky set', creditId: 'max_parata'),
  ]),
);

/// Looks up a decoration by id. Returns null for unknown ids (including
/// null input) so callers can fall back gracefully.
DecorationSpecies? decorationSpeciesById(String? id) =>
    id == null ? null : kDecorationSpecies[id];
