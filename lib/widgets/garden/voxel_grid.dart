// The 3D garden grid. Renders a flat 6×6 grid of tiles on the XZ plane using
// flutter_scene, viewed through an isometric camera that can snap-rotate to
// N / E / S / W with an animated tween.
//
// Responsibilities:
//   - Render the ground + camera + NSEW rotation animation.
//   - Render each Placement as its species' `.glb` model when authored
//     (footprint-aware, uniform scale derived from the AABB and the
//     species' `cellWidth × cellDepth`), or a tier-colored fallback cube
//     otherwise.
//   - Resolve a touch position into a grid cell (yaw-aware ray pick).
//   - Externally-controlled hover highlight (raised + recolored tile) and
//     "placing mode" preview model driven by `hoverCell`, `placingTier`,
//     and `placingSpeciesId` props. The placement gesture itself (pointer
//     tracking, commit, ghost-following-finger) lives in garden_screen.dart
//     so it can also own the 2D overlay layer.
//
// Coordinates:
//   - Grid cells are (i, j) where i, j ∈ [0, rows-1] × [0, cols-1].
//   - Cell centers map to world: x = i - (cols-1)/2,  z = j - (rows-1)/2.
//     The grid is centered on the world origin.
//   - Multi-cell plants anchor at their min-corner cell (gridX, gridY) and
//     render centered on the footprint: footprintCenter = anchor +
//     (cellSize-1)/2 - (gridSize-1)/2 in world units.
//   - +Y is up. The camera always looks at the origin from above + offset.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_scene/scene.dart' as scene3d;
import 'package:vector_math/vector_math.dart' as vm;

import '../../core/plants/plant_species.dart';
import '../../core/scoring/tier.dart';
import '../../models/entry.dart';
import '../../models/placement.dart';
import '../../theme/palette.dart';

enum CardinalDir { north, east, south, west }

extension CardinalDirX on CardinalDir {
  /// Yaw (radians) of the camera around the world +Y axis for this facing.
  /// All directions are offset by 45° so the grid presents as a rhombus
  /// (corner toward the viewer) rather than a square edge-on. Each
  /// successive direction adds 90° CCW.
  double get yaw {
    const isoOffset = math.pi / 4; // 45°
    switch (this) {
      case CardinalDir.south:
        return isoOffset;
      case CardinalDir.west:
        return math.pi / 2 + isoOffset;
      case CardinalDir.north:
        return math.pi + isoOffset;
      case CardinalDir.east:
        return -math.pi / 2 + isoOffset;
    }
  }

  CardinalDir get rotatedCW {
    switch (this) {
      case CardinalDir.north:
        return CardinalDir.east;
      case CardinalDir.east:
        return CardinalDir.south;
      case CardinalDir.south:
        return CardinalDir.west;
      case CardinalDir.west:
        return CardinalDir.north;
    }
  }

  CardinalDir get rotatedCCW {
    switch (this) {
      case CardinalDir.north:
        return CardinalDir.west;
      case CardinalDir.west:
        return CardinalDir.south;
      case CardinalDir.south:
        return CardinalDir.east;
      case CardinalDir.east:
        return CardinalDir.north;
    }
  }
}

/// Grid cell coordinate — (gridX, gridY) integers in the cell index space.
typedef GridCell = ({int gx, int gy});

class VoxelGrid extends StatefulWidget {
  const VoxelGrid({
    super.key,
    this.rows = 6,
    this.cols = 6,
    this.initialFacing = CardinalDir.south,
    this.controller,
    this.placements = const [],
    this.entriesById = const {},
    this.onTapCell,
    this.onTapPlacement,
    this.hoverCell,
    this.placingTier,
    this.placingSpeciesId,
    this.lightTint = const Color(0xFFFFFFFF),
    this.groundSquareSide,
  });

  final int rows;
  final int cols;
  final CardinalDir initialFacing;

  /// Optional external controller. Drives rotation; also exposes a
  /// [VoxelGridController.pickCell] picker that the parent can call to
  /// translate a touch offset into a grid cell.
  final VoxelGridController? controller;

  /// Placements to render as colored cubes on the grid.
  final List<Placement> placements;

  /// Lookup table: placement.sourceEntryId → Entry (for tier color + tap
  /// callback). Placements whose entry is missing render as a default-tier
  /// gray cube.
  final Map<String, Entry> entriesById;

  /// Fired when the user taps an empty cell.
  final void Function(int gridX, int gridY)? onTapCell;

  /// Fired when the user taps a cell that has a placement on it.
  final void Function(Placement placement)? onTapPlacement;

  /// Externally-controlled highlighted cell. When non-null, the tile at
  /// (hoverCell.gx, hoverCell.gy) raises slightly and is recolored bright.
  /// Driven by garden_screen.dart's pointer tracker.
  final GridCell? hoverCell;

  /// When non-null, the underlying ground tiles in the species' footprint
  /// raise to signal where the about-to-be-placed plant will land. The
  /// tier is kept on the prop (rather than just a bool) so future visual
  /// treatments (tinting, outline color) can key off it without re-plumbing.
  final QualityTier? placingTier;

  /// Species id for the ghost preview. When the resolved species has an
  /// authored `.glb`, the ghost renders that model at the correct
  /// footprint and scale. When it doesn't, the ghost falls back to a
  /// tier-colored cube sized to the species' footprint.
  final String? placingSpeciesId;

  /// RGBA color multiplied onto the rendered scene to simulate an overhead
  /// light source. Neutral white (`0xFFFFFFFF`) leaves the scene unchanged;
  /// a warm color tints the garden for golden hour, a cool dim color for
  /// moonlight. Applied via [ColorFiltered] with [BlendMode.modulate] so the
  /// effect is uniform across grass, plants, soil, and placement cubes — no
  /// per-material plumbing required. See [LightingProvider].
  final Color lightTint;

  /// When set, the renderer treats `(widgetWidth, groundSquareSide)` as the
  /// "iso square" and lets the widget be taller — the extra vertical space
  /// above the square renders sky/plants normally (so tall models don't get
  /// clipped at the widget's top edge). The iso grid stays at the SAME
  /// screen pixel position it would have in a plain square viewport because
  /// the projection's horizontal FOV is preserved and the principal point
  /// is shifted up in NDC by the extra-top fraction.
  ///
  /// Null → render normally (centered projection into the full widget,
  /// today's behavior).
  final double? groundSquareSide;

  @override
  State<VoxelGrid> createState() => _VoxelGridState();
}

/// Imperative handle to a [VoxelGrid] — lets a parent widget snap the camera
/// N/E/S/W from outside the subtree AND query the grid's picker.
class VoxelGridController extends ChangeNotifier {
  CardinalDir _facing = CardinalDir.south;
  CardinalDir get facing => _facing;

  void rotateCW() {
    _facing = _facing.rotatedCW;
    notifyListeners();
  }

  void rotateCCW() {
    _facing = _facing.rotatedCCW;
    notifyListeners();
  }

  void setFacing(CardinalDir dir) {
    if (dir == _facing) return;
    _facing = dir;
    notifyListeners();
  }

  /// Set by [VoxelGrid]'s state on attach. Parents call [pickCell] (NOT this
  /// field directly) so the API stays a simple method.
  GridCell? Function(Offset localOffset, Size widgetSize)? picker;

  /// Translate a touch position (local to the VoxelGrid widget) into a grid
  /// cell, or null if the touch doesn't land on the grid. Returns null when
  /// no VoxelGrid is currently attached.
  GridCell? pickCell(Offset localOffset, Size widgetSize) =>
      picker?.call(localOffset, widgetSize);
}

class _VoxelGridState extends State<VoxelGrid>
    with TickerProviderStateMixin {
  // flutter_scene resources
  late final scene3d.Scene _scene;
  late final Future<void> _ready;

  // Rotation animation: tweens from _yawFrom -> _yawTo over the controller.
  late final AnimationController _rotateCtrl;
  double _yawFrom = 0;
  double _yawTo = 0;

  // The "logical" facing — what the user has selected. Camera yaw chases this
  // through _rotateCtrl. Either the external controller or local state owns it.
  late CardinalDir _facing;
  VoxelGridController? _attachedController;

  // Scene-graph node registry — lets us raise grass tiles on hover and
  // add/move/remove placement nodes on prop change.
  final Map<(int, int), scene3d.Node> _tileNodes = {};
  final Map<String, scene3d.Node> _placementNodes = {};

  // Cache of loaded `.glb` assets keyed by path. Storing a Future so
  // concurrent requests for the same asset share one parse pass; the
  // resolved value carries the Mesh + its local AABB so we can
  // instance-share across many wrapper nodes (36 grass tiles, N plants of
  // the same species) without re-parsing.
  final Map<String, Future<_LoadedModel?>> _modelCache = {};


  // Loaded grass model — held in state so [_setTileY] can rebuild a
  // tile's full placement transform with a new Y offset rather than
  // overwriting it with bare identity (which would drop scale + center).
  _LoadedModel? _grassModel;

  // Currently raised highlight cells. Single-cell hover → one entry;
  // multi-cell placing footprint → all covered cells. Set-valued so
  // raising / lowering can diff cleanly when the footprint changes.
  Set<GridCell> _highlightCells = const {};

  // No floating ghost during placing — sharing a `Mesh` instance between
  // an ephemeral ghost node and the committed placement node crashes
  // flutter_scene natively when the ghost is removed (the GPU buffer gets
  // freed under the still-rendered placement). The hovered footprint is
  // signalled by raising the underlying ground tiles via [_setHighlight].

  // Bump to force the painter to re-render after a scene mutation that
  // doesn't change yaw (e.g. material recolor, placement add/remove).
  Object _dirtyToken = Object();


  // Tunables — the iso projection ratio in iso_chunk.dart is 2:1 (tile half
  // width 26 / tile half height 13), which corresponds to pitch = atan(0.5).
  static final double _pitch = math.atan(0.5);
  static const double _cameraDistance = 15; // fits the 45°-rotated diagonal
  static const double _fovDegreesY = 35;

  @override
  void initState() {
    super.initState();
    _facing = widget.controller?.facing ?? widget.initialFacing;
    _yawFrom = _facing.yaw;
    _yawTo = _facing.yaw;

    _scene = scene3d.Scene();

    // Block the painter until BOTH the flutter_scene runtime is up AND the
    // ground tile grid has loaded. Placement sync runs after the grass
    // mesh is cached so plants land on top of the tiled grass on first
    // frame instead of popping in a moment later.
    _ready = Future.wait<void>([
      scene3d.Scene.initializeStaticResources(),
      _buildGround(),
    ]).then((_) {
      _syncPlacementNodes(widget.placements, widget.entriesById);
    });

    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _attachController(widget.controller);
  }

  @override
  void didUpdateWidget(covariant VoxelGrid old) {
    super.didUpdateWidget(old);
    if (widget.controller != old.controller) {
      _detachController();
      _attachController(widget.controller);
    }
    if (!identical(widget.placements, old.placements) ||
        !identical(widget.entriesById, old.entriesById)) {
      _syncPlacementNodes(widget.placements, widget.entriesById);
    }
    if (widget.hoverCell != old.hoverCell ||
        widget.placingTier != old.placingTier ||
        widget.placingSpeciesId != old.placingSpeciesId) {
      final species = speciesById(widget.placingSpeciesId);
      final cells = widget.hoverCell == null || widget.placingTier == null
          ? const <GridCell>[]
          : _footprintCells(widget.hoverCell!, species);
      _setHighlight(cells);
    }
  }

  void _attachController(VoxelGridController? c) {
    _attachedController = c;
    if (c != null) {
      c.picker = (offset, size) => _pickCell(offset, size);
      c.addListener(_onControllerChanged);
      _onControllerChanged();
    }
  }

  void _detachController() {
    final c = _attachedController;
    if (c != null) {
      if (identical(c.picker, _pickCell)) c.picker = null;
      c.picker = null;
      c.removeListener(_onControllerChanged);
    }
    _attachedController = null;
  }

  void _onControllerChanged() {
    final c = _attachedController;
    if (c == null) return;
    _snapTo(c.facing);
  }

  void _snapTo(CardinalDir target) {
    if (target == _facing && !_rotateCtrl.isAnimating) return;

    // Find the current animated yaw so we tween from where we are right now,
    // not from the last snap target (avoids jumps when the user spams rotate).
    final currentYaw = _currentYaw();

    // Choose the shortest signed delta to the target yaw so 90° snaps don't
    // become 270° unwinds.
    final rawTarget = target.yaw;
    final delta = _wrapPi(rawTarget - currentYaw);
    _yawFrom = currentYaw;
    _yawTo = currentYaw + delta;
    _facing = target;

    _rotateCtrl.stop();
    _rotateCtrl.value = 0;
    _rotateCtrl.animateTo(1.0, curve: Curves.easeInOutCubic);
  }

  double _currentYaw() {
    final t = Curves.easeInOutCubic.transform(_rotateCtrl.value);
    return _yawFrom + (_yawTo - _yawFrom) * t;
  }

  /// Wrap an angle delta into (-π, π].
  static double _wrapPi(double a) {
    while (a > math.pi) {
      a -= 2 * math.pi;
    }
    while (a <= -math.pi) {
      a += 2 * math.pi;
    }
    return a;
  }

  // ── Model loading ──────────────────────────────────────────────────────

  // Ground tile scale. Grass is authored on a 16×16×16 canvas (1 voxel =
  // 1 glTF unit out of drububu), and one world cell is 16 voxels, so we
  // scale by 1/16. See docs/voxel-authoring.md.
  //
  // Plants use a different (derived) scale per species — see
  // [_derivedPlantScale]. The voxel canvas convention is irrelevant for
  // plants now: any glb whose XZ AABB is non-zero can render at the
  // correct footprint size.
  static const double _groundScale = 1.0 / 16.0;

  // Y coordinate where plants sit. Grass tiles render from y=0 (ground
  // plane) up to y=1.0 (one cell tall, since the authored grass block is
  // 16 voxels high). Plants placed at this height have their bottom flush
  // with the grass tops via [_placeAt]'s bbox-bottom shift.
  static const double _grassTopY = 1.0;

  Future<_LoadedModel?> _loadModel(String assetPath) {
    return _modelCache.putIfAbsent(assetPath, () async {
      try {
        final root = await scene3d.Node.fromGlbAsset(assetPath);
        final loaded = _extractMeshAndBounds(root);
        if (loaded == null) {
          debugPrint('model has no mesh or bounds ($assetPath)');
        } else if (kDebugMode) {
          // First-load AABB report. Lets you sanity-check a new glb
          // against the species footprint without spelunking in Blender.
          // The "for cellWidth×cellDepth=N×M" lines show what the model
          // would render as at common footprints — pick the species
          // footprint that matches the line you want.
          final w = loaded.bboxMax.x - loaded.bboxMin.x;
          final h = loaded.bboxMax.y - loaded.bboxMin.y;
          final d = loaded.bboxMax.z - loaded.bboxMin.z;
          String preview(int fw, int fd) {
            if (w <= 0 || d <= 0) return '  (degenerate AABB)';
            final s = math.min(fw / w, fd / d);
            return '  for cellWidth×cellDepth=$fw×$fd → '
                'derived scale=${s.toStringAsFixed(3)} → '
                'world size ${(w * s).toStringAsFixed(2)}×'
                '${(h * s).toStringAsFixed(2)}×${(d * s).toStringAsFixed(2)}';
          }
          debugPrint(
              'loaded $assetPath\n'
              '  glTF AABB: x=${w.toStringAsFixed(2)} y=${h.toStringAsFixed(2)} z=${d.toStringAsFixed(2)}\n'
              '${preview(1, 1)}\n'
              '${preview(2, 1)}\n'
              '${preview(4, 4)}');
        }
        return loaded;
      } catch (e, st) {
        debugPrint('model load failed ($assetPath): $e\n$st');
        return null;
      }
    });
  }

  /// Uniform scale that fits [model]'s XZ AABB into a [cellWidth] ×
  /// [cellDepth] footprint. Y comes along for the ride proportionally —
  /// the artist controls model height by how tall they author the glb.
  /// Returns 0 for a degenerate AABB (model.x == 0 or model.z == 0); the
  /// caller treats that as "skip render" so a malformed asset doesn't
  /// blow up the scene.
  double _derivedPlantScale(
    _LoadedModel model,
    int cellWidth,
    int cellDepth,
  ) {
    final w = model.bboxMax.x - model.bboxMin.x;
    final d = model.bboxMax.z - model.bboxMin.z;
    if (w <= 0 || d <= 0) return 0;
    return math.min(cellWidth / w, cellDepth / d);
  }

  /// Walk the loaded importer tree and return the first descendant Mesh
  /// alongside its local-space AABB. The AABB drives the bbox-center +
  /// bbox-bottom shift in [_placeAt]; if we can't get bounds we can't
  /// place the model deterministically, so callers treat null as a soft
  /// failure (the asset just doesn't appear).
  _LoadedModel? _extractMeshAndBounds(scene3d.Node root) {
    final mesh = _findFirstMesh(root);
    if (mesh == null) return null;
    final bounds = mesh.localBounds;
    if (bounds == null) return null;
    return _LoadedModel(mesh, bounds.min.clone(), bounds.max.clone());
  }

  scene3d.Mesh? _findFirstMesh(scene3d.Node node) {
    if (node.mesh != null) return node.mesh;
    for (final child in node.children) {
      final found = _findFirstMesh(child);
      if (found != null) return found;
    }
    return null;
  }

  /// Compose the localTransform that places [m]'s footprint centered on
  /// world (worldX, worldZ), bottom on worldGroundY, with the importer's
  /// glTF→flutter_scene Z-flip re-applied (since we attach the shared
  /// Mesh to a fresh wrapper outside the synthesized importer root).
  ///
  /// [scale] is the uniform world-units-per-glTF-unit factor — `1/16` for
  /// the canonical voxel-authored ground tile, and the species-derived
  /// value from [_derivedPlantScale] for plants.
  ///
  /// Vertex flow (right-to-left): inner-translate puts the mesh's
  /// X/Z-center on origin and bottom on y=0 in local space, then uniform
  /// scale `(s, s, -s)` converts to world units while flipping Z, then
  /// translate moves the result to the world position.
  vm.Matrix4 _placeAt(
    _LoadedModel m,
    double worldX,
    double worldGroundY,
    double worldZ, {
    required double scale,
  }) {
    final centerX = (m.bboxMin.x + m.bboxMax.x) * 0.5;
    final bottomY = m.bboxMin.y;
    final centerZ = (m.bboxMin.z + m.bboxMax.z) * 0.5;
    return vm.Matrix4.identity()
      ..setTranslationRaw(worldX, worldGroundY, worldZ)
      ..scaleByVector3(vm.Vector3(scale, scale, -scale))
      ..translateByDouble(-centerX, -bottomY, -centerZ, 1);
  }

  // ── Ground (tiled grass) ──────────────────────────────────────────────

  Future<void> _buildGround() async {
    final grass =
        await _loadModel('assets/models/ground/grass.glb');
    if (grass == null) return; // soft-fail; scene just renders empty
    _grassModel = grass;
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    for (int i = 0; i < widget.cols; i++) {
      for (int j = 0; j < widget.rows; j++) {
        final node = scene3d.Node(
          name: 'grass_${i}_$j',
          mesh: grass.mesh,
          localTransform:
              _placeAt(grass, i - cx, 0, j - cz, scale: _groundScale),
        );
        _scene.add(node);
        _tileNodes[(i, j)] = node;
      }
    }
    _markDirty();
  }

  // ── Placement node management ──────────────────────────────────────────

  void _syncPlacementNodes(
    List<Placement> placements,
    Map<String, Entry> entriesById,
  ) {
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    final seenIds = <String>{};

    for (final p in placements) {
      seenIds.add(p.id);
      final entry = entriesById[p.sourceEntryId];
      final species = speciesById(entry?.plantSpeciesId);
      final modelPath = species?.modelPath;
      if (modelPath != null && species != null) {
        // Real `.glb` path: load (or hit cache) and instantiate. Async,
        // so it lands a frame or two after the placement diff — fine in
        // practice since species without authored models still use the
        // colored-cube fallback below.
        _syncRealModelPlacement(p, species, modelPath, cx, cz);
      } else {
        _syncFallbackCubePlacement(p, entry, species, cx, cz);
      }
    }

    // Remove nodes for placements that no longer exist.
    final toRemove =
        _placementNodes.keys.where((id) => !seenIds.contains(id)).toList();
    for (final id in toRemove) {
      final node = _placementNodes.remove(id);
      if (node != null) _scene.remove(node);
    }

    _markDirty();
  }

  Future<void> _syncRealModelPlacement(
    Placement p,
    PlantSpecies species,
    String modelPath,
    double cx,
    double cz,
  ) async {
    final model = await _loadModel(modelPath);
    if (!mounted || model == null) return;
    // Bail if this placement was removed (or replaced by a different
    // species) while we were awaiting.
    final stillExpected = widget.placements.any((q) => q.id == p.id);
    if (!stillExpected) return;
    final autoFit =
        _derivedPlantScale(model, species.cellWidth, species.cellDepth);
    if (autoFit <= 0) return; // degenerate asset; skip render
    final scale = autoFit * species.displayScale;
    final fx = p.gridX + (species.cellWidth - 1) / 2.0 - cx;
    final fz = p.gridY + (species.cellDepth - 1) / 2.0 - cz;
    final transform = _placeAt(model, fx, _grassTopY, fz, scale: scale);
    final existing = _placementNodes[p.id];
    if (existing == null) {
      final node = scene3d.Node(
        name: 'placement_${p.id}',
        mesh: model.mesh,
        localTransform: transform,
      );
      _scene.add(node);
      _placementNodes[p.id] = node;
    } else {
      // Mesh swap (species could've changed if the entry was refetched
      // with a new species id — defensive, shouldn't happen today).
      if (!identical(existing.mesh, model.mesh)) {
        existing.mesh = model.mesh;
      }
      existing.localTransform = transform;
    }
    _markDirty();
  }

  void _syncFallbackCubePlacement(
    Placement p,
    Entry? entry,
    PlantSpecies? species,
    double cx,
    double cz,
  ) {
    final color = entry != null
        ? _vec4FromColor(colorForEntry(entry))
        : _vec4FromColor(Palette.inkBone);
    final w = species?.cellWidth ?? 1;
    final d = species?.cellDepth ?? 1;
    final fx = p.gridX + (w - 1) / 2.0 - cx;
    final fz = p.gridY + (d - 1) / 2.0 - cz;
    final transform = vm.Matrix4.identity()
      ..setTranslationRaw(fx, _grassTopY + 0.3, fz);
    final geom = vm.Vector3(w * 0.6, 0.6, d * 0.6);
    final existing = _placementNodes[p.id];
    if (existing == null) {
      final node = scene3d.Node(
        name: 'placement_${p.id}',
        mesh: scene3d.Mesh(
          scene3d.CuboidGeometry(geom),
          scene3d.UnlitMaterial()..baseColorFactor = color,
        ),
        localTransform: transform,
      );
      _scene.add(node);
      _placementNodes[p.id] = node;
    } else {
      existing.localTransform = transform;
      existing.mesh = scene3d.Mesh(
        scene3d.CuboidGeometry(geom),
        scene3d.UnlitMaterial()..baseColorFactor = color,
      );
    }
  }

  // ── Highlight (raised tiles under the finger / placing footprint) ─────

  void _setHighlight(Iterable<GridCell> cells) {
    final next = cells.toSet();
    if (setEquals(next, _highlightCells)) return;
    // Lower tiles that were raised but aren't in the new set.
    for (final c in _highlightCells) {
      if (!next.contains(c)) _setTileY(c.gx, c.gy, 0);
    }
    // Raise tiles that are in the new set but weren't already raised.
    for (final c in next) {
      if (!_highlightCells.contains(c)) _setTileY(c.gx, c.gy, 0.05);
    }
    _highlightCells = next;
    _markDirty();
  }

  void _setTileY(int i, int j, double y) {
    final node = _tileNodes[(i, j)];
    final grass = _grassModel;
    if (node == null || grass == null) return;
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    // Rebuild via _placeAt so the scale + bbox-center shift survive —
    // overwriting with bare identity would shrink the grass tile back to
    // 1 voxel and pull its pivot to the wrong corner.
    node.localTransform =
        _placeAt(grass, i - cx, y, j - cz, scale: _groundScale);
  }

  // ── Footprint helper (used by [_setHighlight]) ────────────────────────

  /// Cells covered by the placing footprint when the user's finger is at
  /// [hover]. The under-finger cell becomes the footprint center (rounded
  /// toward the min corner for even-sided plants), then clamped to keep
  /// the whole footprint on-grid.
  List<GridCell> _footprintCells(GridCell hover, PlantSpecies? species) {
    final w = species?.cellWidth ?? 1;
    final d = species?.cellDepth ?? 1;
    int anchorX = hover.gx - (w - 1) ~/ 2;
    int anchorY = hover.gy - (d - 1) ~/ 2;
    anchorX = anchorX.clamp(0, widget.cols - w);
    anchorY = anchorY.clamp(0, widget.rows - d);
    final cells = <GridCell>[];
    for (int dx = 0; dx < w; dx++) {
      for (int dy = 0; dy < d; dy++) {
        cells.add((gx: anchorX + dx, gy: anchorY + dy));
      }
    }
    return cells;
  }

  void _markDirty() {
    if (!mounted) return;
    setState(() => _dirtyToken = Object());
  }

  // ── Tap → cell ray pick (C-2.2) ────────────────────────────────────────

  /// Build the camera used for rendering AND for ray-picking, given the
  /// current viewport [size] and yaw. When `widget.groundSquareSide` is
  /// set and `< size.height`, the camera (a) widens its vertical FOV so
  /// horizontal FOV stays calibrated to the square's width (= today's 35°),
  /// and (b) shifts the projection's principal point down in NDC so the
  /// camera target lands at the bottom-square's center. The extra space
  /// above the square then becomes pure render area for tall plants.
  scene3d.PerspectiveCamera _buildCamera(double yaw, Size size) {
    final cosP = math.cos(_pitch);
    final sinP = math.sin(_pitch);
    final d = _cameraDistance;
    final groundH =
        (widget.groundSquareSide != null && widget.groundSquareSide! > 0)
            ? math.min(widget.groundSquareSide!, size.height)
            : size.height;
    final fovYRad = 2 *
        math.atan(math.tan(_fovDegreesY * math.pi / 360) * size.height / groundH);
    final extraTop = size.height - groundH;
    final dyNDC = extraTop > 0 ? extraTop / size.height : 0.0;
    return _ShiftedPerspectiveCamera(
      position: vm.Vector3(
          d * cosP * math.sin(yaw), d * sinP, d * cosP * math.cos(yaw)),
      target: vm.Vector3(0, 0, 0),
      up: vm.Vector3(0, 1, 0),
      fovRadiansY: fovYRad,
      dyNDC: dyNDC,
    );
  }

  /// Convert a tap (local to the VoxelGrid widget) to a grid cell, or null
  /// if the tap doesn't land on the grid. Uses the camera matrix that's
  /// active right now, so rotated views just work.
  GridCell? _pickCell(Offset localTap, Size size) {
    if (size.isEmpty) return null;

    final camera = _buildCamera(_currentYaw(), size);

    // Flutter screen-space (y down) → NDC (y up).
    final nx = 2 * localTap.dx / size.width - 1;
    final ny = 1 - 2 * localTap.dy / size.height;

    // Invert the view-projection matrix; unproject points at the near and
    // far depth planes to define a world-space ray.
    // NOTE: vector_math's `target.copyInverse(source)` writes source^-1 into
    // target — argument order matters, the inverse goes INTO the receiver.
    final m = camera.getViewTransform(size);
    final inv = vm.Matrix4.identity();
    final det = inv.copyInverse(m);
    if (det == 0) return null;

    final nearClip = vm.Vector4(nx, ny, 0.0, 1.0);
    final farClip = vm.Vector4(nx, ny, 1.0, 1.0);
    final nearW = inv * nearClip;
    final farW = inv * farClip;
    if (nearW.w == 0 || farW.w == 0) return null;

    final nearP =
        vm.Vector3(nearW.x / nearW.w, nearW.y / nearW.w, nearW.z / nearW.w);
    final farP =
        vm.Vector3(farW.x / farW.w, farW.y / farW.w, farW.z / farW.w);

    final dir = farP - nearP;
    if (dir.y.abs() < 1e-6) return null; // ray parallel to ground

    // Intersect with the grass surface (y = _grassTopY). Grass tiles are 1
    // world unit tall, so picking y=0 would shift the hit point by ~1 cell
    // for the oblique camera angle.
    final t = (_grassTopY - nearP.y) / dir.y;
    if (t < 0) return null; // hit is behind the near plane

    final hitX = nearP.x + dir.x * t;
    final hitZ = nearP.z + dir.z * t;

    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    final i = (hitX + cx).round();
    final j = (hitZ + cz).round();
    if (i < 0 || i >= widget.cols || j < 0 || j >= widget.rows) return null;
    return (gx: i, gy: j);
  }

  Placement? _placementAt(int gx, int gy) {
    for (final p in widget.placements) {
      final entry = widget.entriesById[p.sourceEntryId];
      final s = speciesById(entry?.plantSpeciesId);
      final w = s?.cellWidth ?? 1;
      final d = s?.cellDepth ?? 1;
      if (gx >= p.gridX && gx < p.gridX + w &&
          gy >= p.gridY && gy < p.gridY + d) {
        return p;
      }
    }
    return null;
  }

  void _handleTapUp(TapUpDetails d, Size size) {
    final cell = _pickCell(d.localPosition, size);
    if (cell == null) return;
    final placement = _placementAt(cell.gx, cell.gy);
    if (placement != null) {
      widget.onTapPlacement?.call(placement);
    } else {
      widget.onTapCell?.call(cell.gx, cell.gy);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _detachController();
    _rotateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Failed to initialize flutter_scene:\n${snap.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _handleTapUp(d, size),
              child: ColorFiltered(
                // Multiplicative scene "lighting" — tints grass, plants,
                // soil, ghost cube, and placement cubes in one pass. Driven
                // by SunState.lightTint via the garden screen.
                colorFilter: ColorFilter.mode(
                  widget.lightTint,
                  BlendMode.modulate,
                ),
                child: AnimatedBuilder(
                  animation: _rotateCtrl,
                  builder: (_, __) {
                    return CustomPaint(
                      painter: _VoxelGridPainter(
                        scene: _scene,
                        yaw: _currentYaw(),
                        dirty: _dirtyToken,
                        groundSquareSide: widget.groundSquareSide,
                      ),
                      size: Size.infinite,
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// One loaded authored `.glb` asset: a shareable [scene3d.Mesh] plus the
/// local-space AABB needed to drive [_VoxelGridState._placeAt]. We cache
/// these by asset path so 36 grass tiles or N plant instances of the same
/// species point at the same Mesh without re-parsing the glTF.
class _LoadedModel {
  _LoadedModel(this.mesh, this.bboxMin, this.bboxMax);
  final scene3d.Mesh mesh;
  final vm.Vector3 bboxMin;
  final vm.Vector3 bboxMax;
}

vm.Vector4 _vec4FromColor(Color c) {
  return vm.Vector4(
    (c.r * 255.0).round() / 255.0,
    (c.g * 255.0).round() / 255.0,
    (c.b * 255.0).round() / 255.0,
    c.a,
  );
}

class _VoxelGridPainter extends CustomPainter {
  _VoxelGridPainter({
    required this.scene,
    required this.yaw,
    required this.dirty,
    this.groundSquareSide,
  });

  final scene3d.Scene scene;
  final double yaw;

  /// Sentinel that changes when the scene graph mutates outside of yaw — used
  /// to force a repaint when [shouldRepaint] would otherwise see unchanged
  /// scene + yaw.
  final Object dirty;

  /// See [VoxelGrid.groundSquareSide]. Null = render with a centered
  /// projection into the full widget (today's behavior).
  final double? groundSquareSide;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final pitch = _VoxelGridState._pitch;
    final d = _VoxelGridState._cameraDistance;

    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);
    final cx = d * cosP * math.sin(yaw);
    final cy = d * sinP;
    final cz = d * cosP * math.cos(yaw);

    final groundH = (groundSquareSide != null && groundSquareSide! > 0)
        ? math.min(groundSquareSide!, size.height)
        : size.height;
    final fovYRad = 2 *
        math.atan(math.tan(_VoxelGridState._fovDegreesY * math.pi / 360) *
            size.height /
            groundH);
    final extraTop = size.height - groundH;
    final dyNDC = extraTop > 0 ? extraTop / size.height : 0.0;

    final camera = _ShiftedPerspectiveCamera(
      position: vm.Vector3(cx, cy, cz),
      target: vm.Vector3(0, 0, 0),
      up: vm.Vector3(0, 1, 0),
      fovRadiansY: fovYRad,
      dyNDC: dyNDC,
    );
    scene.render(
      camera,
      canvas,
      viewport: Rect.fromLTWH(0, 0, size.width, size.height),
    );
  }

  @override
  bool shouldRepaint(covariant _VoxelGridPainter old) =>
      old.yaw != yaw ||
      old.scene != scene ||
      old.groundSquareSide != groundSquareSide ||
      !identical(old.dirty, dirty);
}

/// PerspectiveCamera that applies an NDC-Y translation after the standard
/// projection × view matrix. Used to shift the rendered scene downward by
/// [dyNDC] so the camera target lands at a specific bottom-square region
/// of a taller-than-square viewport. See [VoxelGrid.groundSquareSide].
class _ShiftedPerspectiveCamera extends scene3d.PerspectiveCamera {
  _ShiftedPerspectiveCamera({
    required super.position,
    required super.target,
    required super.up,
    required super.fovRadiansY,
    required this.dyNDC,
  });

  /// NDC-Y units to shift the projected image DOWN on screen. 0 = no shift
  /// (standard centered projection).
  final double dyNDC;

  @override
  vm.Matrix4 getViewTransform(Size dimensions) {
    final base = super.getViewTransform(dimensions);
    if (dyNDC == 0) return base;
    final shift = vm.Matrix4.identity()
      ..translateByDouble(0.0, -dyNDC, 0.0, 1);
    return shift * base;
  }
}
