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
//     "placing mode" footprint preview driven by `hoverCell` and
//     `placingSpecies` props (works for both plants and decorations). The
//     placement gesture itself (pointer tracking, commit) lives in
//     garden_screen.dart so it can also own the 2D overlay layer.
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

import '../../core/decorations/decoration_species.dart';
import '../../core/garden_footprint.dart';
import '../../core/placed_species.dart';
import '../../core/plants/plant_species.dart';
import '../../models/decoration_item.dart';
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
    this.decorationPlacements = const [],
    this.entriesById = const {},
    this.onTapCell,
    this.onTapPlacement,
    this.onTapDecoration,
    this.hoverCell,
    this.placingSpecies,
    this.rotatePreviewId,
    this.rotatePreviewRotation,
    this.rotatePreviewInvalid = false,
    this.movePreviewId,
    this.movePreviewAnchor,
    this.movePreviewInvalid = false,
    this.lightTint = const Color(0xFFFFFFFF),
    this.groundSquareSide,
    this.gesturesEnabled = true,
  });

  final int rows;
  final int cols;
  final CardinalDir initialFacing;

  /// Optional external controller. Drives rotation; also exposes a
  /// [VoxelGridController.pickCell] picker that the parent can call to
  /// translate a touch offset into a grid cell.
  final VoxelGridController? controller;

  /// Plant placements (one per gratitude entry that the user has placed).
  final List<Placement> placements;

  /// Owned decorations that are currently placed on the grid. Inventory
  /// (unplaced) decorations live in the inventory panel, not the scene.
  final List<DecorationItem> decorationPlacements;

  /// Lookup table: placement.sourceEntryId → Entry (for tier color + tap
  /// callback). Placements whose entry is missing render as a default-tier
  /// gray cube.
  final Map<String, Entry> entriesById;

  /// Fired when the user taps an empty cell.
  final void Function(int gridX, int gridY)? onTapCell;

  /// Fired when the user taps a cell occupied by a plant placement.
  final void Function(Placement placement)? onTapPlacement;

  /// Fired when the user taps a cell occupied by a placed decoration.
  final void Function(DecorationItem item)? onTapDecoration;

  /// Externally-controlled highlighted cell. When non-null, the tile at
  /// (hoverCell.gx, hoverCell.gy) raises slightly and is recolored bright.
  /// Driven by garden_screen.dart's pointer tracker.
  final GridCell? hoverCell;

  /// When non-null, placing mode is active and the underlying ground
  /// tiles in the species' footprint raise to signal where the about-to-
  /// be-placed item will land. Same prop is used for both plants and
  /// decorations — only [PlacedSpecies.cellWidth] / [PlacedSpecies.cellDepth]
  /// are read here (the ghost model itself isn't rendered separately;
  /// the raised tile footprint communicates the placement).
  final PlacedSpecies? placingSpecies;

  /// Rotate-mode preview. When [rotatePreviewId] matches a placement or
  /// decoration id, that item renders at [rotatePreviewRotation] (0..3)
  /// instead of its persisted rotation, so the user sees the candidate
  /// orientation live before confirming. When [rotatePreviewInvalid] is
  /// true (the rotated footprint is off-grid or overlaps), a translucent
  /// red box is drawn over the item's footprint to signal it can't be
  /// confirmed. All three are driven by garden_screen.dart's rotate mode.
  final String? rotatePreviewId;
  final int? rotatePreviewRotation;
  final bool rotatePreviewInvalid;

  /// Move-mode preview. When [movePreviewId] matches a placement or
  /// decoration id, that item renders at [movePreviewAnchor] (its candidate
  /// min-corner cell) instead of its persisted position, so the user sees
  /// the item being carried as they drag. When [movePreviewInvalid] is true
  /// (the target footprint is off-grid or overlaps), a translucent red box
  /// is drawn over the target so Confirm can be gated. Driven by
  /// garden_screen.dart's move mode.
  final String? movePreviewId;
  final GridCell? movePreviewAnchor;
  final bool movePreviewInvalid;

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

  /// When true, the inner [GestureDetector] reacts to scale (pinch-zoom),
  /// single-finger pan-when-zoomed, and single-finger swipe-rotate.
  /// Disabled while the screen owns the pointer layer (placing or moving
  /// an item) — see garden_screen.dart.
  final bool gesturesEnabled;

  @override
  State<VoxelGrid> createState() => _VoxelGridState();
}

/// Snapshot of the camera's view state — yaw (facing), zoom, pan, and the
/// plant-focus NDC-Y shift. Used by [VoxelGridController.snapshotCamera] /
/// [restoreCamera] so the screen can save the view, push in on a plant, and
/// animate back to exactly where the user was.
typedef CameraSnapshot = ({
  double zoom,
  double panX,
  double panZ,
  double focusDy,
  CardinalDir facing,
});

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

  /// Camera-control callbacks installed by [VoxelGrid]'s state on attach.
  /// Parents call the public methods below (NOT these fields directly).
  Future<void> Function(
    double worldX,
    double worldZ, {
    required double zoom,
    required double focusDy,
  })? focusOnWorldImpl;
  CameraSnapshot Function()? snapshotCameraImpl;
  Future<void> Function({
    required double zoom,
    required double panX,
    required double panZ,
    required double focusDy,
  })? restoreCameraImpl;

  /// Translate a touch position (local to the VoxelGrid widget) into a grid
  /// cell, or null if the touch doesn't land on the grid. Returns null when
  /// no VoxelGrid is currently attached.
  GridCell? pickCell(Offset localOffset, Size widgetSize) =>
      picker?.call(localOffset, widgetSize);

  /// Smoothly animate the camera to look at `(worldX, worldZ)` on the ground
  /// plane at the requested zoom, with an optional NDC-Y shift to lift the
  /// focused point above bottom-sheet UI (`focusDy` = 0 → no shift; 0.33 →
  /// scene rendered ~1/3 lower so the focused point sits in the upper third).
  Future<void> focusOnWorld(
    double worldX,
    double worldZ, {
    required double zoom,
    required double focusDy,
  }) async {
    final f = focusOnWorldImpl;
    if (f == null) return;
    await f(worldX, worldZ, zoom: zoom, focusDy: focusDy);
  }

  /// Capture the current camera state so it can be restored later.
  CameraSnapshot? snapshotCamera() => snapshotCameraImpl?.call();

  /// Smoothly animate the camera back to a previously-captured state.
  Future<void> restoreCamera({
    required double zoom,
    required double panX,
    required double panZ,
    required double focusDy,
  }) async {
    final f = restoreCameraImpl;
    if (f == null) return;
    await f(zoom: zoom, panX: panX, panZ: panZ, focusDy: focusDy);
  }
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

  // Live camera-view state. Gestures write these directly; animated
  // transitions (focusOnWorld / restoreCamera / pinch snap-back) tween
  // through the _Ctrl pairs below and read via _current* helpers.
  double _zoom = 1.0;
  double _zoomFrom = 1.0;
  double _zoomTo = 1.0;
  late final AnimationController _zoomCtrl;

  vm.Vector2 _pan = vm.Vector2.zero();
  vm.Vector2 _panFrom = vm.Vector2.zero();
  vm.Vector2 _panTo = vm.Vector2.zero();
  late final AnimationController _panCtrl;

  // NDC-Y shift used by plant-focus to lift the focused world point above
  // a bottom sheet. 0 = no shift (default). Stacks onto the existing
  // groundSquareSide shift in _buildCamera.
  double _focusDyNDC = 0.0;
  double _focusDyFrom = 0.0;
  double _focusDyTo = 0.0;
  late final AnimationController _focusCtrl;

  // Per-gesture scratch (set in _onScaleStart, read in _onScaleUpdate/End).
  double _scaleStartZoom = 1.0;
  vm.Vector2 _scaleStartPan = vm.Vector2.zero();
  Offset _scaleStartFocalLocal = Offset.zero;
  Offset _singleDragAccum = Offset.zero;
  bool _gestureWasPinch = false;

  // Scene-graph node registry — lets us raise grass tiles on hover and
  // add/move/remove placement nodes on prop change. Plants and decorations
  // are kept in separate maps because they're diffed against separate
  // upstream lists; the keys are the row ids (UUIDs from their respective
  // tables, so collisions are essentially impossible but a separate map
  // makes the diffing logic clearer either way).
  final Map<(int, int), scene3d.Node> _tileNodes = {};
  final Map<String, scene3d.Node> _placementNodes = {};
  final Map<String, scene3d.Node> _decorationNodes = {};

  // Translucent red box drawn over an item's footprint while a rotate- or
  // move-mode preview is invalid (off-grid / overlapping). Null when no
  // invalid preview is active.
  scene3d.Node? _previewOverlayNode;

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

  // Pinch-zoom + swipe-rotate tuning. `_minZoom = 1.0` means today's view
  // (no zoom-out beyond the authored garden). Pan range scales with zoom
  // so at zoom=1 pan is locked to (0, 0).
  static const double _minZoom = 1.0;
  static const double _maxZoom = 3.0;
  // Single-finger drag at zoom=1 is interpreted as a swipe-rotate intent
  // on release if horizontal travel exceeds this in px AND dominates
  // vertical travel by at least the dominance ratio.
  static const double _swipeRotateThresholdPx = 36.0;
  static const double _swipeDominanceRatio = 1.5;
  // After a pinch, if the user lifted at almost-base-zoom, snap cleanly
  // back to 1.0 so the view doesn't end up trapped a couple % zoomed in.
  static const double _zoomSnapBackEpsilon = 0.05;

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
      _syncDecorationNodes(widget.decorationPlacements);
    });

    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _zoomCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _panCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _focusCtrl = AnimationController(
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
    final previewChanged = widget.rotatePreviewId != old.rotatePreviewId ||
        widget.rotatePreviewRotation != old.rotatePreviewRotation ||
        widget.rotatePreviewInvalid != old.rotatePreviewInvalid ||
        widget.movePreviewId != old.movePreviewId ||
        widget.movePreviewAnchor != old.movePreviewAnchor ||
        widget.movePreviewInvalid != old.movePreviewInvalid;
    if (!identical(widget.placements, old.placements) ||
        !identical(widget.entriesById, old.entriesById) ||
        previewChanged) {
      _syncPlacementNodes(widget.placements, widget.entriesById);
    }
    if (!identical(widget.decorationPlacements, old.decorationPlacements) ||
        previewChanged) {
      _syncDecorationNodes(widget.decorationPlacements);
    }
    if (widget.hoverCell != old.hoverCell ||
        widget.placingSpecies != old.placingSpecies) {
      final cells =
          widget.hoverCell == null || widget.placingSpecies == null
              ? const <GridCell>[]
              : _footprintCells(widget.hoverCell!, widget.placingSpecies);
      _setHighlight(cells);
    }
  }

  void _attachController(VoxelGridController? c) {
    _attachedController = c;
    if (c != null) {
      c.picker = (offset, size) => _pickCell(offset, size);
      c.focusOnWorldImpl = _focusOnWorld;
      c.snapshotCameraImpl = _snapshotCamera;
      c.restoreCameraImpl = _restoreCamera;
      c.addListener(_onControllerChanged);
      _onControllerChanged();
    }
  }

  void _detachController() {
    final c = _attachedController;
    if (c != null) {
      c.picker = null;
      c.focusOnWorldImpl = null;
      c.snapshotCameraImpl = null;
      c.restoreCameraImpl = null;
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

  // ── Camera-state interpolators ─────────────────────────────────────────

  double _currentZoom() {
    if (!_zoomCtrl.isAnimating) return _zoom;
    final t = Curves.easeInOutCubic.transform(_zoomCtrl.value);
    return _zoomFrom + (_zoomTo - _zoomFrom) * t;
  }

  vm.Vector2 _currentPan() {
    if (!_panCtrl.isAnimating) return _pan;
    final t = Curves.easeInOutCubic.transform(_panCtrl.value);
    return _panFrom + (_panTo - _panFrom) * t;
  }

  double _currentFocusDyNDC() {
    if (!_focusCtrl.isAnimating) return _focusDyNDC;
    final t = Curves.easeInOutCubic.transform(_focusCtrl.value);
    return _focusDyFrom + (_focusDyTo - _focusDyFrom) * t;
  }

  vm.Vector2 _clampPanForZoom(vm.Vector2 want, double zoom) {
    // At zoom=1, panMax=0 → pan locked to origin (no room to pan since the
    // whole authored grid is visible). As zoom increases, the user can
    // pan toward the grid edges.
    final panMax = (widget.cols / 2.0) * (1 - 1 / zoom);
    return vm.Vector2(
      want.x.clamp(-panMax, panMax),
      want.y.clamp(-panMax, panMax),
    );
  }

  vm.Vector2 _clampPan(vm.Vector2 want) => _clampPanForZoom(want, _zoom);

  // ── Animated transitions (used by plant-focus + pinch snap-back) ──────

  Future<void> _animateZoomTo(double target) async {
    final clamped = target.clamp(_minZoom, _maxZoom);
    if ((_zoom - clamped).abs() < 1e-4) return;
    _zoomFrom = _zoom;
    _zoomTo = clamped;
    _zoomCtrl.stop();
    await _zoomCtrl.forward(from: 0);
    if (!mounted) return;
    setState(() => _zoom = _zoomTo);
  }

  /// Animate pan to [target]. Clamping is the caller's responsibility so
  /// `_focusOnWorld` can clamp against the *target* zoom (which gives a
  /// wider pan range) rather than the current zoom (which may still be 1).
  Future<void> _animatePanTo(vm.Vector2 target) async {
    if ((_pan - target).length < 1e-4) return;
    _panFrom = _pan.clone();
    _panTo = target.clone();
    _panCtrl.stop();
    await _panCtrl.forward(from: 0);
    if (!mounted) return;
    setState(() => _pan = _panTo.clone());
  }

  Future<void> _animateFocusDyTo(double target) async {
    if ((_focusDyNDC - target).abs() < 1e-4) return;
    _focusDyFrom = _focusDyNDC;
    _focusDyTo = target;
    _focusCtrl.stop();
    await _focusCtrl.forward(from: 0);
    if (!mounted) return;
    setState(() => _focusDyNDC = _focusDyTo);
  }

  Future<void> _focusOnWorld(
    double worldX,
    double worldZ, {
    required double zoom,
    required double focusDy,
  }) async {
    // Clamp against the *target* zoom — at zoom=1 the pan range is 0,
    // so clamping against the current zoom (often 1) would snap the
    // target back to origin and the focus would never reach the plant.
    final clampedTarget =
        _clampPanForZoom(vm.Vector2(worldX, worldZ), zoom);
    await Future.wait([
      _animateZoomTo(zoom),
      _animatePanTo(clampedTarget),
      _animateFocusDyTo(focusDy),
    ]);
  }

  CameraSnapshot _snapshotCamera() {
    final pan = _currentPan();
    return (
      zoom: _currentZoom(),
      panX: pan.x,
      panZ: pan.y,
      focusDy: _currentFocusDyNDC(),
      facing: _facing,
    );
  }

  Future<void> _restoreCamera({
    required double zoom,
    required double panX,
    required double panZ,
    required double focusDy,
  }) async {
    final clampedTarget = _clampPanForZoom(vm.Vector2(panX, panZ), zoom);
    await Future.wait([
      _animateZoomTo(zoom),
      _animatePanTo(clampedTarget),
      _animateFocusDyTo(focusDy),
    ]);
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
  /// X/Z-center on origin and bottom on y=0 in local space, then an
  /// optional Y-axis yaw spins the centered model about its own footprint
  /// center, then uniform scale `(s, s, -s)` converts to world units while
  /// flipping Z, then translate moves the result to the world position.
  ///
  /// [yawRadians] is `rotation * pi/2` for placed items (0 for ground
  /// tiles). It's applied AFTER the centering translate (so the spin is
  /// about the model's center, not the world origin) and BEFORE the
  /// Z-flipping scale — composing the rotation with the flip on the same Z
  /// axis keeps a UI-CCW step looking CCW on-screen.
  vm.Matrix4 _placeAt(
    _LoadedModel m,
    double worldX,
    double worldGroundY,
    double worldZ, {
    required double scale,
    double yawRadians = 0,
  }) {
    final centerX = (m.bboxMin.x + m.bboxMax.x) * 0.5;
    final bottomY = m.bboxMin.y;
    final centerZ = (m.bboxMin.z + m.bboxMax.z) * 0.5;
    return vm.Matrix4.identity()
      ..setTranslationRaw(worldX, worldGroundY, worldZ)
      ..scaleByVector3(vm.Vector3(scale, scale, -scale))
      ..rotateY(yawRadians)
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
      final rotation = _effectiveRotation(p.id, p.rotation);
      final (:gx, :gy) = _effectivePosition(p.id, p.gridX, p.gridY);
      if (modelPath != null && species != null) {
        // Real `.glb` path: load (or hit cache) and instantiate. Async,
        // so it lands a frame or two after the placement diff — fine in
        // practice since species without authored models still use the
        // colored-cube fallback below.
        _syncRealModelNode(
          id: p.id,
          gridX: gx,
          gridY: gy,
          rotation: rotation,
          species: species,
          modelPath: modelPath,
          cx: cx,
          cz: cz,
          nodes: _placementNodes,
          nodeName: 'placement_${p.id}',
          stillExpected: () => widget.placements.any((q) => q.id == p.id),
        );
      } else {
        _syncFallbackCubeNode(
          id: p.id,
          gridX: gx,
          gridY: gy,
          rotation: rotation,
          species: species,
          cx: cx,
          cz: cz,
          color: entry != null
              ? _vec4FromColor(colorForEntry(entry))
              : _vec4FromColor(Palette.inkBone),
          nodes: _placementNodes,
          nodeName: 'placement_${p.id}',
        );
      }
    }

    _pruneNodes(_placementNodes, seenIds);
    _syncPreviewOverlay();
    _markDirty();
  }

  void _syncDecorationNodes(List<DecorationItem> items) {
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    final seenIds = <String>{};

    for (final d in items) {
      // Skip inventory rows — only placed copies belong on the grid.
      final gx = d.gridX;
      final gy = d.gridY;
      if (gx == null || gy == null) continue;
      final species = decorationSpeciesById(d.speciesId);
      if (species == null) continue; // orphan id; render nothing
      seenIds.add(d.id);
      final (gx: egx, gy: egy) = _effectivePosition(d.id, gx, gy);
      _syncRealModelNode(
        id: d.id,
        gridX: egx,
        gridY: egy,
        rotation: _effectiveRotation(d.id, d.rotation),
        species: species,
        modelPath: species.modelPath,
        cx: cx,
        cz: cz,
        nodes: _decorationNodes,
        nodeName: 'decoration_${d.id}',
        stillExpected: () =>
            widget.decorationPlacements.any((q) => q.id == d.id && q.isPlaced),
      );
    }

    _pruneNodes(_decorationNodes, seenIds);
    _syncPreviewOverlay();
    _markDirty();
  }

  /// Rotation to render [id] at: the live rotate-mode preview value when
  /// this item is the one being rotated, otherwise its persisted rotation.
  int _effectiveRotation(String id, int persisted) =>
      (widget.rotatePreviewId == id && widget.rotatePreviewRotation != null)
          ? widget.rotatePreviewRotation!
          : persisted;

  /// Position to render [id] at: the live move-mode preview anchor when this
  /// item is the one being moved, otherwise its persisted grid position.
  ({int gx, int gy}) _effectivePosition(String id, int gridX, int gridY) =>
      (widget.movePreviewId == id && widget.movePreviewAnchor != null)
          ? (gx: widget.movePreviewAnchor!.gx, gy: widget.movePreviewAnchor!.gy)
          : (gx: gridX, gy: gridY);

  /// Add/remove the translucent red footprint box for whichever preview
  /// (rotate XOR move — they're mutually exclusive) is currently invalid.
  /// We overlay a blended box (rather than recoloring the shared GLB mesh,
  /// which is unsafe in flutter_scene) so the model still shows through,
  /// bathed in red, communicating "can't confirm here".
  void _syncPreviewOverlay() {
    if (_previewOverlayNode != null) {
      _scene.remove(_previewOverlayNode!);
      _previewOverlayNode = null;
    }
    final bool rotateInvalid = widget.rotatePreviewId != null &&
        widget.rotatePreviewRotation != null &&
        widget.rotatePreviewInvalid;
    final bool moveInvalid = widget.movePreviewId != null &&
        widget.movePreviewAnchor != null &&
        widget.movePreviewInvalid;
    if (!rotateInvalid && !moveInvalid) return;
    final String id =
        rotateInvalid ? widget.rotatePreviewId! : widget.movePreviewId!;

    // Resolve the item's persisted footprint dims + anchor + rotation
    // (plant first, then decoration).
    int? gx, gy, cw, cd, rot;
    for (final p in widget.placements) {
      if (p.id != id) continue;
      final s = speciesById(widget.entriesById[p.sourceEntryId]?.plantSpeciesId);
      gx = p.gridX;
      gy = p.gridY;
      cw = s?.cellWidth ?? 1;
      cd = s?.cellDepth ?? 1;
      rot = p.rotation;
      break;
    }
    if (gx == null) {
      for (final dItem in widget.decorationPlacements) {
        if (dItem.id != id || dItem.gridX == null || dItem.gridY == null) {
          continue;
        }
        final s = decorationSpeciesById(dItem.speciesId);
        gx = dItem.gridX;
        gy = dItem.gridY;
        cw = s?.cellWidth ?? 1;
        cd = s?.cellDepth ?? 1;
        rot = dItem.rotation;
        break;
      }
    }
    if (gx == null || gy == null) return;

    // Apply the active preview's override: rotate changes the rotation
    // (anchor fixed); move changes the anchor (rotation fixed).
    if (rotateInvalid) {
      rot = widget.rotatePreviewRotation!;
    } else {
      gx = widget.movePreviewAnchor!.gx;
      gy = widget.movePreviewAnchor!.gy;
    }

    final (:w, :d) = rotatedDims(cw ?? 1, cd ?? 1, rot ?? 0);
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    final fx = gx + (w - 1) / 2.0 - cx;
    final fz = gy + (d - 1) / 2.0 - cz;
    final node = scene3d.Node(
      name: 'preview_invalid_overlay',
      mesh: scene3d.Mesh(
        scene3d.CuboidGeometry(vm.Vector3(w.toDouble(), 1.2, d.toDouble())),
        _TranslucentUnlitMaterial()
          ..baseColorFactor = vm.Vector4(0.92, 0.22, 0.22, 0.45),
      ),
      localTransform: vm.Matrix4.identity()
        ..setTranslationRaw(fx, _grassTopY + 0.6, fz),
    );
    _scene.add(node);
    _previewOverlayNode = node;
  }

  void _pruneNodes(Map<String, scene3d.Node> map, Set<String> keep) {
    final toRemove = map.keys.where((id) => !keep.contains(id)).toList();
    for (final id in toRemove) {
      final node = map.remove(id);
      if (node != null) _scene.remove(node);
    }
  }

  Future<void> _syncRealModelNode({
    required String id,
    required int gridX,
    required int gridY,
    required int rotation,
    required PlacedSpecies species,
    required String modelPath,
    required double cx,
    required double cz,
    required Map<String, scene3d.Node> nodes,
    required String nodeName,
    required bool Function() stillExpected,
  }) async {
    final model = await _loadModel(modelPath);
    if (!mounted || model == null) return;
    // Bail if the source row was removed (or replaced) while we were
    // awaiting the model parse.
    if (!stillExpected()) return;
    final autoFit =
        _derivedPlantScale(model, species.cellWidth, species.cellDepth);
    if (autoFit <= 0) return; // degenerate asset; skip render
    final scale = autoFit * species.displayScale;
    // Scale fits the model to its authored (cellWidth × cellDepth); the yaw
    // then spins that fitted footprint, so the effective grid extent uses
    // the rotation-swapped dims to keep the model centered on its cells.
    final (:w, :d) = rotatedDims(species.cellWidth, species.cellDepth, rotation);
    final fx = gridX + (w - 1) / 2.0 - cx;
    final fz = gridY + (d - 1) / 2.0 - cz;
    final transform = _placeAt(model, fx, _grassTopY, fz,
        scale: scale, yawRadians: rotation * math.pi / 2);
    final existing = nodes[id];
    if (existing == null) {
      final node = scene3d.Node(
        name: nodeName,
        mesh: model.mesh,
        localTransform: transform,
      );
      _scene.add(node);
      nodes[id] = node;
    } else {
      if (!identical(existing.mesh, model.mesh)) {
        existing.mesh = model.mesh;
      }
      existing.localTransform = transform;
    }
    _markDirty();
  }

  void _syncFallbackCubeNode({
    required String id,
    required int gridX,
    required int gridY,
    required int rotation,
    required PlacedSpecies? species,
    required double cx,
    required double cz,
    required vm.Vector4 color,
    required Map<String, scene3d.Node> nodes,
    required String nodeName,
  }) {
    final (:w, :d) = rotatedDims(
        species?.cellWidth ?? 1, species?.cellDepth ?? 1, rotation);
    final fx = gridX + (w - 1) / 2.0 - cx;
    final fz = gridY + (d - 1) / 2.0 - cz;
    final transform = vm.Matrix4.identity()
      ..setTranslationRaw(fx, _grassTopY + 0.3, fz);
    final geom = vm.Vector3(w * 0.6, 0.6, d * 0.6);
    final existing = nodes[id];
    if (existing == null) {
      final node = scene3d.Node(
        name: nodeName,
        mesh: scene3d.Mesh(
          scene3d.CuboidGeometry(geom),
          scene3d.UnlitMaterial()..baseColorFactor = color,
        ),
        localTransform: transform,
      );
      _scene.add(node);
      nodes[id] = node;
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
  List<GridCell> _footprintCells(GridCell hover, PlacedSpecies? species) {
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
  /// current viewport [size], yaw, zoom, pan, and an extra NDC-Y shift
  /// used for plant-focus framing.
  ///
  /// `zoom == 1.0` reproduces today's view; higher values push in by
  /// dividing the orbit distance. `panXZ` shifts both the camera target
  /// AND the camera position (orbit-around-target), keeping yaw rotation
  /// centered on the new look-at point. `extraDyNDC` stacks on top of the
  /// existing `groundSquareSide` shift — NDC-Y translates compose by
  /// addition since both are post-projection.
  ///
  /// When `widget.groundSquareSide` is set and `< size.height`, the
  /// camera (a) widens its vertical FOV so horizontal FOV stays
  /// calibrated to the square's width (= today's 35°), and (b) shifts
  /// the projection's principal point down in NDC so the camera target
  /// lands at the bottom-square's center.
  scene3d.PerspectiveCamera _buildCamera({
    required double yaw,
    required double zoom,
    required vm.Vector2 panXZ,
    required double extraDyNDC,
    required Size size,
  }) {
    final cosP = math.cos(_pitch);
    final sinP = math.sin(_pitch);
    final d = _cameraDistance / zoom;
    final groundH =
        (widget.groundSquareSide != null && widget.groundSquareSide! > 0)
            ? math.min(widget.groundSquareSide!, size.height)
            : size.height;
    final fovYRad = 2 *
        math.atan(math.tan(_fovDegreesY * math.pi / 360) * size.height / groundH);
    final extraTop = size.height - groundH;
    final baseDyNDC = extraTop > 0 ? extraTop / size.height : 0.0;
    final target = vm.Vector3(panXZ.x, 0, panXZ.y);
    final orbit = vm.Vector3(
      d * cosP * math.sin(yaw),
      d * sinP,
      d * cosP * math.cos(yaw),
    );
    return _ShiftedPerspectiveCamera(
      position: target + orbit,
      target: target,
      up: vm.Vector3(0, 1, 0),
      fovRadiansY: fovYRad,
      dyNDC: baseDyNDC + extraDyNDC,
    );
  }

  /// Build the camera that matches the *current live* yaw/zoom/pan/focus
  /// state — used by the renderer, picker, and gesture-time unproject.
  scene3d.PerspectiveCamera _currentCamera(Size size) => _buildCamera(
        yaw: _currentYaw(),
        zoom: _currentZoom(),
        panXZ: _currentPan(),
        extraDyNDC: _currentFocusDyNDC(),
        size: size,
      );

  /// Unproject a screen position to a 3D point on the grass-top plane
  /// (y = `_grassTopY`) using the supplied camera. Returns null if the
  /// ray is parallel to the ground or hits behind the near plane.
  ///
  /// NOTE: vector_math's `target.copyInverse(source)` writes source^-1 into
  /// target — argument order matters, the inverse goes INTO the receiver.
  vm.Vector3? _unprojectToGround(
    Offset localTap,
    Size size,
    scene3d.PerspectiveCamera camera,
  ) {
    if (size.isEmpty) return null;

    // Flutter screen-space (y down) → NDC (y up).
    final nx = 2 * localTap.dx / size.width - 1;
    final ny = 1 - 2 * localTap.dy / size.height;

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
    if (dir.y.abs() < 1e-6) return null;

    // Intersect with the grass surface (y = _grassTopY). Grass tiles are 1
    // world unit tall, so picking y=0 would shift the hit point by ~1 cell
    // for the oblique camera angle.
    final t = (_grassTopY - nearP.y) / dir.y;
    if (t < 0) return null;
    return vm.Vector3(
      nearP.x + dir.x * t,
      _grassTopY,
      nearP.z + dir.z * t,
    );
  }

  /// Convert a tap (local to the VoxelGrid widget) to a grid cell, or null
  /// if the tap doesn't land on the grid. Uses the camera matrix that's
  /// active right now, so rotated / zoomed / panned views just work.
  GridCell? _pickCell(Offset localTap, Size size) {
    if (size.isEmpty) return null;
    final hit = _unprojectToGround(localTap, size, _currentCamera(size));
    if (hit == null) return null;
    final cx = (widget.cols - 1) / 2.0;
    final cz = (widget.rows - 1) / 2.0;
    final i = (hit.x + cx).round();
    final j = (hit.z + cz).round();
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

  DecorationItem? _decorationAt(int gx, int gy) {
    for (final item in widget.decorationPlacements) {
      final ix = item.gridX;
      final iy = item.gridY;
      if (ix == null || iy == null) continue;
      final species = decorationSpeciesById(item.speciesId);
      final w = species?.cellWidth ?? 1;
      final h = species?.cellDepth ?? 1;
      if (gx >= ix && gx < ix + w && gy >= iy && gy < iy + h) {
        return item;
      }
    }
    return null;
  }

  // ── Scale / pan / swipe-rotate gestures ───────────────────────────────

  void _onScaleStart(ScaleStartDetails d) {
    // Read live (possibly mid-animation) values so the gesture takes
    // over exactly where the eye is. Then commit those values back to
    // the direct fields BEFORE stopping the controllers — otherwise the
    // visible position would snap to the stale pre-animation value the
    // moment _zoomCtrl.stop() flips isAnimating to false.
    final liveZoom = _currentZoom();
    final livePan = _currentPan();
    _scaleStartZoom = liveZoom;
    _scaleStartPan = livePan.clone();
    _scaleStartFocalLocal = d.localFocalPoint;
    _singleDragAccum = Offset.zero;
    _gestureWasPinch = d.pointerCount >= 2;
    _zoom = liveZoom;
    _pan = livePan.clone();
    // Cancel any in-flight zoom/pan animation so the finger wins. Yaw
    // animation (rotate snap) is intentionally NOT cancelled — letting it
    // finish while the user is zooming feels natural.
    _zoomCtrl.stop();
    _panCtrl.stop();
  }

  void _onScaleUpdate(ScaleUpdateDetails d, Size size) {
    if (d.pointerCount >= 2) {
      _gestureWasPinch = true;
      final newZoom =
          (_scaleStartZoom * d.scale).clamp(_minZoom, _maxZoom).toDouble();
      // Focal-point-stable pinch: the world point under the starting
      // focal point should stay under the current focal point. Compute
      // both via _unprojectToGround on cameras built at the START pan
      // (so the math is consistent), one at start zoom and one at the
      // new zoom — the difference becomes a pan adjustment.
      final camOld = _buildCamera(
        yaw: _currentYaw(),
        zoom: _scaleStartZoom,
        panXZ: _scaleStartPan,
        extraDyNDC: _currentFocusDyNDC(),
        size: size,
      );
      final camNew = _buildCamera(
        yaw: _currentYaw(),
        zoom: newZoom,
        panXZ: _scaleStartPan,
        extraDyNDC: _currentFocusDyNDC(),
        size: size,
      );
      final worldUnderStart =
          _unprojectToGround(_scaleStartFocalLocal, size, camOld);
      final worldUnderNow =
          _unprojectToGround(d.localFocalPoint, size, camNew);
      vm.Vector2 nextPan = _scaleStartPan;
      if (worldUnderStart != null && worldUnderNow != null) {
        nextPan = _scaleStartPan +
            vm.Vector2(
              worldUnderStart.x - worldUnderNow.x,
              worldUnderStart.z - worldUnderNow.z,
            );
      }
      setState(() {
        _zoom = newZoom;
        _pan = _clampPanForZoom(nextPan, newZoom);
      });
      return;
    }

    if (_zoom > _minZoom + 1e-3) {
      // Single-finger pan when zoomed in. World follows finger: the
      // world point that was under the focal point at gesture start
      // should remain under it now. Use unprojected ground deltas off
      // the gesture-start camera for exact correspondence regardless of
      // yaw / pitch.
      final camStart = _buildCamera(
        yaw: _currentYaw(),
        zoom: _scaleStartZoom,
        panXZ: _scaleStartPan,
        extraDyNDC: _currentFocusDyNDC(),
        size: size,
      );
      final worldStart =
          _unprojectToGround(_scaleStartFocalLocal, size, camStart);
      final worldNow = _unprojectToGround(d.localFocalPoint, size, camStart);
      if (worldStart == null || worldNow == null) return;
      final nextPan = _scaleStartPan +
          vm.Vector2(
            worldStart.x - worldNow.x,
            worldStart.z - worldNow.z,
          );
      setState(() {
        _pan = _clampPan(nextPan);
      });
      return;
    }

    // Single-finger drag at base zoom: accumulate for release-time swipe
    // classification. No live camera mutation — the rotation is a snap,
    // not a continuous follow.
    _singleDragAccum += d.focalPointDelta;
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (!_gestureWasPinch && _zoom <= _minZoom + 1e-3) {
      // Classify the just-finished single-finger drag.
      final dx = _singleDragAccum.dx;
      final dy = _singleDragAccum.dy;
      if (dx.abs() > _swipeRotateThresholdPx &&
          dx.abs() > _swipeDominanceRatio * dy.abs()) {
        // Drag-right → camera orbits CW; drag-left → CCW.
        if (dx > 0) {
          if (_attachedController != null) {
            _attachedController!.rotateCW();
          } else {
            _snapTo(_facing.rotatedCW);
          }
        } else {
          if (_attachedController != null) {
            _attachedController!.rotateCCW();
          } else {
            _snapTo(_facing.rotatedCCW);
          }
        }
      }
    }

    // Snap cleanly back to base zoom if the user lifted within a couple
    // % of 1.0 — avoids a "stuck slightly zoomed" state.
    if (_zoom > _minZoom && _zoom < _minZoom + _zoomSnapBackEpsilon) {
      _animateZoomTo(_minZoom);
      _animatePanTo(vm.Vector2.zero());
    }

    _singleDragAccum = Offset.zero;
    _gestureWasPinch = false;
  }

  void _handleTapUp(TapUpDetails d, Size size) {
    final cell = _pickCell(d.localPosition, size);
    if (cell == null) return;
    // Decorations win over plants on a cell collision — they're usually
    // the dominant visual on the tile, and the same cell can't actually
    // host both today (collision check forbids it).
    final decoration = _decorationAt(cell.gx, cell.gy);
    if (decoration != null) {
      widget.onTapDecoration?.call(decoration);
      return;
    }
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
    _zoomCtrl.dispose();
    _panCtrl.dispose();
    _focusCtrl.dispose();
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
              onScaleStart: widget.gesturesEnabled ? _onScaleStart : null,
              onScaleUpdate: widget.gesturesEnabled
                  ? (d) => _onScaleUpdate(d, size)
                  : null,
              onScaleEnd: widget.gesturesEnabled ? _onScaleEnd : null,
              child: ColorFiltered(
                // Multiplicative scene "lighting" — tints grass, plants,
                // soil, ghost cube, and placement cubes in one pass. Driven
                // by SunState.lightTint via the garden screen.
                colorFilter: ColorFilter.mode(
                  widget.lightTint,
                  BlendMode.modulate,
                ),
                child: AnimatedBuilder(
                  animation: Listenable.merge(
                    [_rotateCtrl, _zoomCtrl, _panCtrl, _focusCtrl],
                  ),
                  builder: (_, __) {
                    final pan = _currentPan();
                    return CustomPaint(
                      painter: _VoxelGridPainter(
                        scene: _scene,
                        buildCamera: _currentCamera,
                        cameraKey: (
                          yaw: _currentYaw(),
                          zoom: _currentZoom(),
                          panX: pan.x,
                          panZ: pan.y,
                          focusDy: _currentFocusDyNDC(),
                          groundSquareSide: widget.groundSquareSide,
                        ),
                        dirty: _dirtyToken,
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

/// [scene3d.UnlitMaterial] is opaque by default, which would make the
/// rotate-invalid overlay box occlude the model behind it. Overriding
/// [isOpaque] routes its draw into the renderer's blended pass so the
/// box's alpha (`< 1`) lets the model show through, tinted red.
class _TranslucentUnlitMaterial extends scene3d.UnlitMaterial {
  @override
  bool isOpaque() => false;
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
    required this.buildCamera,
    required this.cameraKey,
    required this.dirty,
  });

  final scene3d.Scene scene;

  /// Closure that builds the camera matching the current live yaw / zoom /
  /// pan / focus shift. The state owns all the math — the painter just
  /// calls this with the current canvas size.
  final scene3d.PerspectiveCamera Function(Size) buildCamera;

  /// All the scalar inputs to [buildCamera] flattened into a record, so
  /// [shouldRepaint] can do a cheap value comparison without invoking the
  /// closure or comparing matrices.
  final ({
    double yaw,
    double zoom,
    double panX,
    double panZ,
    double focusDy,
    double? groundSquareSide,
  }) cameraKey;

  /// Sentinel that changes when the scene graph mutates outside of the
  /// camera key — used to force a repaint when [shouldRepaint] would
  /// otherwise see unchanged camera + scene.
  final Object dirty;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    scene.render(
      buildCamera(size),
      canvas,
      viewport: Rect.fromLTWH(0, 0, size.width, size.height),
    );
  }

  @override
  bool shouldRepaint(covariant _VoxelGridPainter old) =>
      old.cameraKey != cameraKey ||
      old.scene != scene ||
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
