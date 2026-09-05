import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/decorations/decoration_species.dart';
import '../core/decorations/inventory_view.dart';
import '../core/garden_footprint.dart';
import '../core/inventory_view.dart';
import '../core/placed_species.dart';
import '../core/plants/plant_species.dart';
import '../models/decoration_item.dart';
import '../models/entry.dart';
import '../models/placement.dart';
import '../providers/decorations_provider.dart';
import '../providers/entries_provider.dart';
import '../providers/lighting_provider.dart';
import '../providers/placements_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/plant_preview.dart';
import '../widgets/common/seed_pill.dart';
import '../widgets/common/sky_scene.dart';
import '../widgets/common/tab_bar.dart';
import '../widgets/debug/time_of_day_controls.dart';
import '../widgets/garden/dialogue_bubble.dart';
import '../widgets/garden/gear_pill.dart';
import '../widgets/garden/inventory_fab.dart';
import '../widgets/garden/inventory_panel.dart';
import '../widgets/garden/plant_info_sheet.dart';
import '../widgets/garden/voxel_grid.dart';
import 'entry_screen.dart';
import 'seeds_screen.dart';
import 'settings_screen.dart';

class GardenScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;

  /// When true on first mount, automatically pops the entry-creation sheet
  /// after the screen settles. Set by HomeShell when another tab's seeds
  /// sheet routes the user here via its Write action.
  final bool autoOpenEntryOnce;

  /// Called once after [autoOpenEntryOnce] is consumed so HomeShell can
  /// clear the flag and avoid re-firing on subsequent rebuilds.
  final VoidCallback? onEntryAutoOpenConsumed;

  const GardenScreen({
    super.key,
    required this.onTabChange,
    this.autoOpenEntryOnce = false,
    this.onEntryAutoOpenConsumed,
  });

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

/// Active "place this thing" gesture, set when the user long-presses an
/// inventory card. Exactly one of [entryId] / [decorationItemId] is set.
/// [species] is the resolved PlacedSpecies for both — used by the ghost
/// footprint and the commit's bounds check.
class _PlacingItem {
  final PlacedSpecies species;
  final String? entryId;
  final String? decorationItemId;

  const _PlacingItem.plant({
    required String this.entryId,
    required PlantSpecies plantSpecies,
  })  : species = plantSpecies,
        decorationItemId = null;

  const _PlacingItem.decoration({
    required String this.decorationItemId,
    required DecorationSpecies decorationSpecies,
  })  : species = decorationSpecies,
        entryId = null;

  bool get isDecoration => decorationItemId != null;
}

/// "User tapped Move on an existing item" pending state. The detail sheet
/// closes and a move overlay appears; [anchor] is the live candidate
/// min-corner cell, updated as the user drags or taps the grid, and
/// rendered live by [VoxelGrid]. Nothing is committed until the user taps
/// Confirm.
class _MovePending {
  final String id;
  final bool isDecoration;
  final GridCell anchor;
  const _MovePending({
    required this.id,
    required this.isDecoration,
    required this.anchor,
  });

  _MovePending copyWith({GridCell? anchor}) => _MovePending(
        id: id,
        isDecoration: isDecoration,
        anchor: anchor ?? this.anchor,
      );
}

/// "User tapped Rotate on an existing item" pending state. The detail sheet
/// is closed and a rotate overlay is shown; [previewRotation] (0..3) tracks
/// the candidate orientation as the user taps the rotate chips, rendered
/// live by [VoxelGrid]. [cameraSnapshot] is the user's pre-focus view,
/// restored on cancel (and after the reopened sheet on confirm dismisses).
class _RotatePending {
  final String id;
  final bool isDecoration;
  final int previewRotation;
  final CameraSnapshot? cameraSnapshot;
  const _RotatePending({
    required this.id,
    required this.isDecoration,
    required this.previewRotation,
    required this.cameraSnapshot,
  });

  _RotatePending copyWith({int? previewRotation}) => _RotatePending(
        id: id,
        isDecoration: isDecoration,
        previewRotation: previewRotation ?? this.previewRotation,
        cameraSnapshot: cameraSnapshot,
      );
}

// Garden grid dimensions. Must match the `rows`/`cols` defaults passed to
// `VoxelGrid` below — they're hardcoded here so the placing-mode anchor
// clamp can run without reaching into the controller.
const int _kGridRows = 6;
const int _kGridCols = 6;

class _GardenScreenState extends State<GardenScreen> {
  bool _inventoryOpen = false;
  _MovePending? _movePending;
  // Debug-only toggle for the date caption, rotation pill, and time-of-day
  // bar. The bottom-right dev button flips this in debug builds.
  bool _devOverlaysVisible = true;
  final VoxelGridController _voxelCtrl = VoxelGridController();

  // Hold-and-drag placing state. `_hoverCell` is the cell under the
  // finger right now (drives the in-grid ghost + tile highlights).
  _PlacingItem? _placingItem;
  GridCell? _hoverCell;
  final GlobalKey _voxelKey = GlobalKey();

  // Rotate-mode state, set when the user taps Rotate on a detail sheet.
  _RotatePending? _rotatePending;
  // Snapshot of the user's view captured by the most recent
  // [_focusAndShowSheet] call, so [_enterRotateMode] (which fires from
  // inside the sheet, without access to that local) can carry it forward.
  CameraSnapshot? _activeFocusSnapshot;

  @override
  void initState() {
    super.initState();
    if (widget.autoOpenEntryOnce) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onEntryAutoOpenConsumed?.call();
        _openEntryModal();
      });
    }
  }

  @override
  void dispose() {
    _voxelCtrl.dispose();
    super.dispose();
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x6A2E2A20),
      useSafeArea: false,
      builder: (_) => const SettingsSheet(),
    );
  }

  void _openSeeds() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x6A2E2A20),
      useSafeArea: false,
      builder: (_) => SeedsSheet(onWriteEntry: _openEntryModal),
    );
  }

  void _openEntryModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (_) => const EntryScreen(),
    );
  }

  Map<String, Entry> _entriesByIdSnapshot() {
    final entries = context.read<EntriesProvider>().entries;
    return {for (final e in entries) e.id: e};
  }

  PlantSpecies? _resolvePlantSpecies(
    Placement p,
    Map<String, Entry> entriesById,
  ) =>
      speciesById(entriesById[p.sourceEntryId]?.plantSpeciesId);

  SpeciesResolver _plantSpeciesResolver(Map<String, Entry> entriesById) =>
      (p) => _resolvePlantSpecies(p, entriesById);

  /// Merged footprint list from both providers — the collision check needs
  /// to know about every occupant of the grid regardless of kind.
  Iterable<OccupiedFootprint> _allOccupied(
    PlacementsProvider placements,
    DecorationsProvider decorations,
    Map<String, Entry> entriesById,
  ) sync* {
    yield* placements.occupiedFootprints(_plantSpeciesResolver(entriesById));
    yield* decorations.occupiedFootprints();
  }

  void _enterPlacingMode(String entryId, String? speciesId) {
    final plantSpecies = speciesById(speciesId);
    if (plantSpecies == null) return;
    setState(() {
      _placingItem = _PlacingItem.plant(
        entryId: entryId,
        plantSpecies: plantSpecies,
      );
      _inventoryOpen = false;
      _hoverCell = null;
      _movePending = null;
    });
  }

  void _enterPlacingDecoration(DecorationItem item, DecorationSpecies species) {
    setState(() {
      _placingItem = _PlacingItem.decoration(
        decorationItemId: item.id,
        decorationSpecies: species,
      );
      _inventoryOpen = false;
      _hoverCell = null;
      _movePending = null;
    });
  }

  // ── Move mode ──────────────────────────────────────────────────────────

  void _enterMoveMode(
    String id, {
    required bool isDecoration,
    required GridCell currentAnchor,
  }) {
    setState(() {
      _movePending = _MovePending(
        id: id,
        isDecoration: isDecoration,
        anchor: currentAnchor,
      );
      _placingItem = null;
      _rotatePending = null;
      _hoverCell = null;
    });
  }

  /// Footprint dims + rotation of the item currently being moved, or null if
  /// it vanished (e.g. removed underneath us).
  ({int cw, int cd, int rotation})? _movingFootprint(_MovePending mp) {
    if (mp.isDecoration) {
      final item = context.read<DecorationsProvider>().itemById(mp.id);
      if (item == null) return null;
      final s = decorationSpeciesById(item.speciesId);
      return (cw: s?.cellWidth ?? 1, cd: s?.cellDepth ?? 1, rotation: item.rotation);
    }
    final entriesById = _entriesByIdSnapshot();
    final p = context
        .read<PlacementsProvider>()
        .placements
        .firstWhere((p) => p.id == mp.id, orElse: () => _missing);
    if (identical(p, _missing)) return null;
    final s = _resolvePlantSpecies(p, entriesById);
    return (cw: s?.cellWidth ?? 1, cd: s?.cellDepth ?? 1, rotation: p.rotation);
  }

  /// Update the move preview to center the dragged footprint on [global]'s
  /// cell, clamped on-grid. Picks outside the grid widget keep the current
  /// anchor (so dragging off-grid or onto the button bar doesn't jitter it).
  void _updateMovePreview(Offset global) {
    final mp = _movePending;
    if (mp == null) return;
    final hover = _pickFromGlobal(global);
    if (hover == null) return;
    final fp = _movingFootprint(mp);
    if (fp == null) return;
    final (:w, :d) = rotatedDims(fp.cw, fp.cd, fp.rotation);
    int ax = (hover.gx - (w - 1) ~/ 2).clamp(0, _kGridCols - w);
    int ay = (hover.gy - (d - 1) ~/ 2).clamp(0, _kGridRows - d);
    final next = (gx: ax, gy: ay);
    if (next == mp.anchor) return;
    setState(() => _movePending = mp.copyWith(anchor: next));
  }

  void _onMovePointerDown(PointerDownEvent e) => _updateMovePreview(e.position);
  void _onMovePointerMove(PointerMoveEvent e) => _updateMovePreview(e.position);
  void _onMovePointerUp(PointerUpEvent e) => _updateMovePreview(e.position);

  /// Whether the move preview's target footprint is on-grid and clear of
  /// other occupants (ignoring the moving item itself).
  bool _moveValid() {
    final mp = _movePending;
    if (mp == null) return true;
    final fp = _movingFootprint(mp);
    if (fp == null) return false;
    final (:w, :d) = rotatedDims(fp.cw, fp.cd, fp.rotation);
    if (!footprintIsInBounds(mp.anchor.gx, mp.anchor.gy, w, d,
        rows: _kGridRows, cols: _kGridCols)) {
      return false;
    }
    final placements = context.read<PlacementsProvider>();
    final decorations = context.read<DecorationsProvider>();
    final entriesById = _entriesByIdSnapshot();
    return footprintIsFree(
      mp.anchor.gx,
      mp.anchor.gy,
      w,
      d,
      _allOccupied(placements, decorations, entriesById),
      ignoreId: mp.id,
    );
  }

  void _cancelMove() => setState(() => _movePending = null);

  Future<void> _confirmMove() async {
    final mp = _movePending;
    if (mp == null) return;
    if (!_moveValid()) return; // guard: shouldn't fire when invalid
    final placements = context.read<PlacementsProvider>();
    final decorations = context.read<DecorationsProvider>();
    setState(() => _movePending = null);
    try {
      if (mp.isDecoration) {
        await decorations.move(
            id: mp.id, gridX: mp.anchor.gx, gridY: mp.anchor.gy);
      } else {
        await placements.move(
            id: mp.id, gridX: mp.anchor.gx, gridY: mp.anchor.gy);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not move: $e')),
      );
    }
  }

  Future<void> _commitPlacement(_PlacingItem placing, GridCell hover) async {
    final entriesById = _entriesByIdSnapshot();
    final placements = context.read<PlacementsProvider>();
    final decorations = context.read<DecorationsProvider>();
    final species = placing.species;

    setState(() {
      _placingItem = null;
      _hoverCell = null;
    });

    // Treat the hovered cell as the footprint center; clamp the derived
    // min-corner anchor so the whole footprint stays on the 6×6 grid.
    int anchorX = hover.gx - (species.cellWidth - 1) ~/ 2;
    int anchorY = hover.gy - (species.cellDepth - 1) ~/ 2;
    anchorX = anchorX.clamp(0, _kGridCols - species.cellWidth);
    anchorY = anchorY.clamp(0, _kGridRows - species.cellDepth);

    if (!footprintIsInBounds(
      anchorX,
      anchorY,
      species.cellWidth,
      species.cellDepth,
      rows: _kGridRows,
      cols: _kGridCols,
    )) {
      return;
    }
    if (!footprintIsFree(
      anchorX,
      anchorY,
      species.cellWidth,
      species.cellDepth,
      _allOccupied(placements, decorations, entriesById),
    )) {
      return;
    }

    try {
      if (placing.isDecoration) {
        await decorations.placeFromInventory(
          id: placing.decorationItemId!,
          gridX: anchorX,
          gridY: anchorY,
        );
      } else {
        await placements.place(
          entryId: placing.entryId!,
          gridX: anchorX,
          gridY: anchorY,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not place: $e')),
      );
    }
  }

  /// Convert a global (screen-space) pointer position to a grid cell using
  /// the VoxelGrid's RenderBox. Returns null if the picker isn't ready or
  /// the position is outside the grid widget's bounds.
  GridCell? _pickFromGlobal(Offset global) {
    final box = _voxelKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(global);
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx >= box.size.width ||
        local.dy >= box.size.height) {
      return null;
    }
    return _voxelCtrl.pickCell(local, box.size);
  }

  void _onPlacingPointerMove(PointerMoveEvent e) {
    if (_placingItem == null) return;
    setState(() {
      _hoverCell = _pickFromGlobal(e.position);
    });
  }

  void _onPlacingPointerUp(PointerUpEvent e) {
    final placing = _placingItem;
    if (placing == null) return;
    final cell = _pickFromGlobal(e.position) ?? _hoverCell;
    if (cell != null) {
      _commitPlacement(placing, cell);
    } else {
      setState(() {
        _placingItem = null;
        _hoverCell = null;
      });
    }
  }

  void _onPlacingPointerCancel(PointerCancelEvent e) {
    setState(() {
      _placingItem = null;
      _hoverCell = null;
    });
  }

  /// Push the camera in on the cell `(gridX, gridY)` for a species of
  /// footprint `cw × cd`, show [sheetBuilder]'s modal with no scrim, then
  /// animate back to the user's prior view when the sheet dismisses.
  ///
  /// Negative `focusDy` shifts the projected scene UP on screen so the
  /// focused model ends up centered in the visible area above the bottom
  /// sheet (positive would push it down, behind the sheet — see the
  /// `_ShiftedPerspectiveCamera` convention in voxel_grid.dart).
  /// When [skipZoom] is true the camera is left exactly where it is (used
  /// when reopening the detail sheet right after a rotate-confirm, since
  /// we're already focused on the item) and [presetSnapshot] is the view to
  /// restore when this sheet dismisses. Otherwise the camera pushes in and
  /// the prior view is snapshotted for restore.
  Future<void> _focusAndShowSheet({
    required int gridX,
    required int gridY,
    required int cw,
    required int cd,
    required WidgetBuilder sheetBuilder,
    double zoom = 2.2,
    double focusDy = 0.4,
    bool skipZoom = false,
    CameraSnapshot? presetSnapshot,
  }) async {
    CameraSnapshot? snapshot;
    if (skipZoom) {
      snapshot = presetSnapshot;
    } else {
      final worldX = gridX + (cw - 1) / 2.0 - (_kGridCols - 1) / 2.0;
      final worldZ = gridY + (cd - 1) / 2.0 - (_kGridRows - 1) / 2.0;
      snapshot = _voxelCtrl.snapshotCamera();
      await _voxelCtrl.focusOnWorld(
        worldX,
        worldZ,
        zoom: zoom,
        focusDy: focusDy,
      );
      if (!mounted) return;
    }
    _activeFocusSnapshot = snapshot;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // Transparent barrier: the camera push-in replaces the dim
      // backdrop. Tap-outside still dismisses via the modal route.
      barrierColor: Colors.transparent,
      useSafeArea: true,
      builder: sheetBuilder,
    );

    if (!mounted) return;
    // The user tapped Rotate from inside the sheet — rotate mode now owns
    // the camera (stays zoomed). Skip the restore so it doesn't pull back.
    if (_rotatePending != null) return;
    if (snapshot == null) return;
    await _voxelCtrl.restoreCamera(
      zoom: snapshot.zoom,
      panX: snapshot.panX,
      panZ: snapshot.panZ,
      focusDy: snapshot.focusDy,
    );
  }

  Future<void> _openPlantInfo(
    Placement placement,
    Map<String, Entry> entriesById, {
    bool skipZoom = false,
    CameraSnapshot? presetSnapshot,
  }) async {
    final entry = entriesById[placement.sourceEntryId];
    final species = _resolvePlantSpecies(placement, entriesById);
    final cw = species?.cellWidth ?? 1;
    final cd = species?.cellDepth ?? 1;

    await _focusAndShowSheet(
      gridX: placement.gridX,
      gridY: placement.gridY,
      cw: cw,
      cd: cd,
      skipZoom: skipZoom,
      presetSnapshot: presetSnapshot,
      sheetBuilder: (_) => PlantInfoSheet(
        placement: placement,
        entry: entry,
        onMove: () => _enterMoveMode(
          placement.id,
          isDecoration: false,
          currentAnchor: (gx: placement.gridX, gy: placement.gridY),
        ),
        onRotate: () => _enterRotateMode(
          placement.id,
          isDecoration: false,
          initialRotation: placement.rotation,
        ),
        onTend: _openEntryModal,
      ),
    );
  }

  Future<void> _openDecorationInfo(
    DecorationItem item, {
    bool skipZoom = false,
    CameraSnapshot? presetSnapshot,
  }) async {
    final species = decorationSpeciesById(item.speciesId);
    if (species == null) return;
    final gridX = item.gridX;
    final gridY = item.gridY;
    // Defensive: only placed decorations are tappable, so gridX/gridY
    // should always be set when we reach here.
    if (gridX == null || gridY == null) return;

    await _focusAndShowSheet(
      gridX: gridX,
      gridY: gridY,
      cw: species.cellWidth,
      cd: species.cellDepth,
      skipZoom: skipZoom,
      presetSnapshot: presetSnapshot,
      sheetBuilder: (_) => _DecorationInfoSheet(
        species: species,
        onMove: () => _enterMoveMode(
          item.id,
          isDecoration: true,
          currentAnchor: (gx: gridX, gy: gridY),
        ),
        onRotate: () => _enterRotateMode(
          item.id,
          isDecoration: true,
          initialRotation: item.rotation,
        ),
        onUnearth: () async {
          await context.read<DecorationsProvider>().unearth(item.id);
        },
      ),
    );
  }

  // ── Rotate mode ────────────────────────────────────────────────────────

  void _enterRotateMode(
    String id, {
    required bool isDecoration,
    required int initialRotation,
  }) {
    setState(() {
      _rotatePending = _RotatePending(
        id: id,
        isDecoration: isDecoration,
        previewRotation: initialRotation,
        cameraSnapshot: _activeFocusSnapshot,
      );
      _placingItem = null;
      _movePending = null;
      _hoverCell = null;
    });
  }

  void _rotateCW() {
    final rp = _rotatePending;
    if (rp == null) return;
    setState(() => _rotatePending =
        rp.copyWith(previewRotation: (rp.previewRotation + 1) % 4));
  }

  void _rotateCCW() {
    final rp = _rotatePending;
    if (rp == null) return;
    setState(() => _rotatePending =
        rp.copyWith(previewRotation: (rp.previewRotation + 3) % 4));
  }

  Future<void> _cancelRotate() async {
    final rp = _rotatePending;
    if (rp == null) return;
    final snap = rp.cameraSnapshot;
    setState(() => _rotatePending = null);
    if (snap == null) return;
    await _voxelCtrl.restoreCamera(
      zoom: snap.zoom,
      panX: snap.panX,
      panZ: snap.panZ,
      focusDy: snap.focusDy,
    );
  }

  Future<void> _confirmRotate() async {
    final rp = _rotatePending;
    if (rp == null) return;
    if (!_rotatePreviewValid()) return; // guard: shouldn't fire when invalid
    final snap = rp.cameraSnapshot;
    final placements = context.read<PlacementsProvider>();
    final decorations = context.read<DecorationsProvider>();

    setState(() => _rotatePending = null);

    try {
      if (rp.isDecoration) {
        await decorations.rotate(id: rp.id, rotation: rp.previewRotation);
      } else {
        await placements.rotate(id: rp.id, rotation: rp.previewRotation);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not rotate: $e')),
      );
      return;
    }
    if (!mounted) return;

    // Reopen the detail sheet without re-zooming (we're still focused), so
    // its dismiss restores the user's original view via [snap].
    if (rp.isDecoration) {
      final item = decorations.itemById(rp.id);
      if (item == null) return;
      await _openDecorationInfo(item, skipZoom: true, presetSnapshot: snap);
    } else {
      final entriesById = _entriesByIdSnapshot();
      final placement = placements.placements
          .firstWhere((p) => p.id == rp.id, orElse: () => _missing);
      if (identical(placement, _missing)) return;
      await _openPlantInfo(placement, entriesById,
          skipZoom: true, presetSnapshot: snap);
    }
  }

  /// Whether the current rotate preview's footprint is on-grid and clear of
  /// other occupants. The anchor (min-corner) stays put during rotation;
  /// only the effective extent swaps via [rotatedDims].
  bool _rotatePreviewValid() {
    final rp = _rotatePending;
    if (rp == null) return true;
    final placements = context.read<PlacementsProvider>();
    final decorations = context.read<DecorationsProvider>();
    final entriesById = _entriesByIdSnapshot();

    int anchorX, anchorY, cw, cd;
    if (rp.isDecoration) {
      final item = decorations.itemById(rp.id);
      if (item == null || item.gridX == null || item.gridY == null) {
        return false;
      }
      final s = decorationSpeciesById(item.speciesId);
      anchorX = item.gridX!;
      anchorY = item.gridY!;
      cw = s?.cellWidth ?? 1;
      cd = s?.cellDepth ?? 1;
    } else {
      final placement = placements.placements
          .firstWhere((p) => p.id == rp.id, orElse: () => _missing);
      if (identical(placement, _missing)) return false;
      final s = _resolvePlantSpecies(placement, entriesById);
      anchorX = placement.gridX;
      anchorY = placement.gridY;
      cw = s?.cellWidth ?? 1;
      cd = s?.cellDepth ?? 1;
    }

    final (:w, :d) = rotatedDims(cw, cd, rp.previewRotation);
    if (!footprintIsInBounds(anchorX, anchorY, w, d,
        rows: _kGridRows, cols: _kGridCols)) {
      return false;
    }
    return footprintIsFree(
      anchorX,
      anchorY,
      w,
      d,
      _allOccupied(placements, decorations, entriesById),
      ignoreId: rp.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<EntriesProvider>().entries;
    final placementsProvider = context.watch<PlacementsProvider>();
    final decorationsProvider = context.watch<DecorationsProvider>();
    final placements = placementsProvider.placements;
    final placedEntryIds = placementsProvider.placedEntryIds;
    final plantGroups = groupPlantsForInventory(entries, placedEntryIds);
    final decorationGroups =
        groupDecorationsForInventory(decorationsProvider.inventory);
    final placedDecorations = decorationsProvider.placed.toList();
    final entriesById = {for (final e in entries) e.id: e};
    final lightTint = context.watch<LightingProvider>().state.lightTint;
    // Validity of the live rotate / move previews (true when not in that
    // mode). Drives both the red overlay prop and the Confirm pill.
    final rotateValid = _rotatePreviewValid();
    final moveValid = _moveValid();

    // Layout math for the extended-upward grid viewport.
    final mq = MediaQuery.of(context);
    final safeTop = mq.padding.top;
    final screenWidth = mq.size.width;
    const double gridTopOld = 170.0;
    final double extraTop = (gridTopOld - safeTop).clamp(0.0, double.infinity);
    final double widgetHeight = screenWidth + extraTop;

    return Listener(
      behavior: HitTestBehavior.translucent,
      // Placing owns the pointer for hold-and-drag-then-drop; move uses the
      // same raw-pointer layer for drag/tap-to-position (but commits via the
      // Confirm button, not on release). Picks outside the grid are ignored.
      onPointerDown: _movePending != null ? _onMovePointerDown : null,
      onPointerMove: _placingItem != null
          ? _onPlacingPointerMove
          : (_movePending != null ? _onMovePointerMove : null),
      onPointerUp: _placingItem != null
          ? _onPlacingPointerUp
          : (_movePending != null ? _onMovePointerUp : null),
      onPointerCancel:
          _placingItem != null ? _onPlacingPointerCancel : null,
      child: Stack(
        children: [
          const SkyScene(),

          Positioned(
            top: safeTop,
            left: 0,
            right: 0,
            child: SizedBox(
              height: widgetHeight,
              child: VoxelGrid(
                key: _voxelKey,
                controller: _voxelCtrl,
                placements: placements,
                decorationPlacements: placedDecorations,
                entriesById: entriesById,
                // Tap-to-open is disabled while placing / moving / rotating;
                // empty-cell taps in those modes are handled by the screen
                // Listener (or ignored). Idle empty-cell taps do nothing.
                onTapPlacement: (_placingItem == null &&
                        _rotatePending == null &&
                        _movePending == null)
                    ? (p) => _openPlantInfo(p, entriesById)
                    : null,
                onTapDecoration: (_placingItem == null &&
                        _rotatePending == null &&
                        _movePending == null)
                    ? _openDecorationInfo
                    : null,
                hoverCell: _hoverCell,
                placingSpecies: _placingItem?.species,
                rotatePreviewId: _rotatePending?.id,
                rotatePreviewRotation: _rotatePending?.previewRotation,
                rotatePreviewInvalid:
                    _rotatePending != null && !rotateValid,
                movePreviewId: _movePending?.id,
                movePreviewAnchor: _movePending?.anchor,
                movePreviewInvalid: _movePending != null && !moveValid,
                lightTint: lightTint,
                groundSquareSide: screenWidth,
                // Disable pinch/pan/swipe while the screen owns the
                // pointer layer (placing), a move-mode tap is pending, or
                // a rotate preview is active — all rely on event ownership.
                gesturesEnabled: _placingItem == null &&
                    _movePending == null &&
                    _rotatePending == null,
              ),
            ),
          ),

          if (_devOverlaysVisible)
            Positioned(
              top: gridTopOld + screenWidth + 14,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GardenRotateControls(controller: _voxelCtrl),
                  if (kDebugMode) ...[
                    const SizedBox(height: 8),
                    const TimeOfDayDebugBar(),
                  ],
                ],
              ),
            ),

          Positioned(
            top: 72,
            left: 18,
            child: GestureDetector(
              onTap: _openSeeds,
              child: const SeedPill(),
            ),
          ),

          Positioned(
            top: 72,
            right: 18,
            child: GestureDetector(
              onTap: _openSettings,
              child: const GearPill(),
            ),
          ),

          // Caption pill:
          //   placing → "Drop on a cell to plant" / "...to place"
          //   moving  → "Tap a cell to move"
          //   idle    → today's day of week (only when dev overlays are on)
          if (_placingItem != null ||
              _movePending != null ||
              _rotatePending != null ||
              _devOverlaysVisible)
            Positioned(
              top: 120,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Palette.paperHi,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Palette.inkLine, width: 1.5),
                  ),
                  child: Text(
                    _captionText(),
                    style: AppText.caveat(
                      size: 20,
                      weight: FontWeight.w700,
                      color: Palette.mossDk,
                    ),
                  ),
                ),
              ),
            ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 200,
            child: AnimatedSlide(
              offset: _inventoryOpen ? Offset.zero : const Offset(0, 1.4),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: _inventoryOpen ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !_inventoryOpen,
                  child: InventoryPanel(
                    plantGroups: plantGroups,
                    decorationGroups: decorationGroups,
                    placedEntryIds: placedEntryIds,
                    onClose: () => setState(() => _inventoryOpen = false),
                    onPlantHoldStart: (group, entry) =>
                        _enterPlacingMode(entry.id, entry.plantSpeciesId),
                    onDecorationHoldStart: (group, item) =>
                        _enterPlacingDecoration(item, group.species),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 20,
            bottom: 82,
            child: InventoryFab(
              // Total owned items across both inventory tabs — plants
              // (entries, placed or not) and decorations (placed or in
              // inventory). Matches the sum of the panel's two tab
              // counters.
              count: entries.length + decorationsProvider.all.length,
              isOpen: _inventoryOpen,
              onTap: () => setState(() => _inventoryOpen = !_inventoryOpen),
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomDock(
              onTabChange: widget.onTabChange,
              onPlantTap: _openEntryModal,
            ),
          ),

          // Move-mode controls: Cancel / Confirm. Confirm is dimmed and
          // inert while the target footprint is invalid (overlap).
          if (_movePending != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 220,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FlatPill(label: 'Cancel', onTap: _cancelMove),
                    const SizedBox(width: 10),
                    _FlatPill(
                      label: 'Confirm',
                      primary: true,
                      onTap: moveValid ? _confirmMove : null,
                    ),
                  ],
                ),
              ),
            ),

          // Rotate-mode controls: two rotate chips + Cancel / Confirm.
          // Confirm is dimmed and inert while the preview is invalid.
          if (_rotatePending != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 220,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RotateChip(
                      icon: Icons.rotate_left_rounded,
                      onTap: _rotateCW,
                    ),
                    const SizedBox(width: 12),
                    _RotateChip(
                      icon: Icons.rotate_right_rounded,
                      onTap: _rotateCCW,
                    ),
                    const SizedBox(width: 12),
                    _FlatPill(label: 'Cancel', onTap: _cancelRotate),
                    const SizedBox(width: 10),
                    _FlatPill(
                      label: 'Confirm',
                      primary: true,
                      onTap: rotateValid ? _confirmRotate : null,
                    ),
                  ],
                ),
              ),
            ),

          if (kDebugMode)
            Positioned(
              right: 20,
              bottom: 82,
              child: _DevOverlayToggle(
                on: _devOverlaysVisible,
                onTap: () => setState(
                    () => _devOverlaysVisible = !_devOverlaysVisible),
              ),
            ),
        ],
      ),
    );
  }

  String _captionText() {
    final placing = _placingItem;
    if (placing != null) {
      return placing.isDecoration
          ? 'Drop on a cell to place'
          : 'Drop on a cell to plant';
    }
    if (_movePending != null) return 'Drag or tap a spot, then Confirm';
    if (_rotatePending != null) return 'Rotate to a new orientation';
    return DateFormat('EEEE').format(DateTime.now());
  }
}

/// Sentinel for `firstWhere` when the user moved an already-deleted item.
final _missing = Placement(
  id: '__missing__',
  userId: '',
  sourceEntryId: '',
  gridX: -1,
  gridY: -1,
  placedAt: DateTime.fromMillisecondsSinceEpoch(0),
  growthBoostHours: 0,
  lastGratitudeAt: null,
);

class _DevOverlayToggle extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const _DevOverlayToggle({required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? Palette.mossDk : Palette.paperHi,
          border: Border.all(color: Palette.inkLine, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          'DEV',
          style: AppText.nunito(
            size: 10,
            weight: FontWeight.w800,
            color: on ? Palette.cream : Palette.ink,
          ).copyWith(letterSpacing: 0.6),
        ),
      ),
    );
  }
}

class _BottomDock extends StatelessWidget {
  final ValueChanged<AppTab> onTabChange;
  final VoidCallback onPlantTap;

  const _BottomDock({required this.onTabChange, required this.onPlantTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomTabBar(
              active: AppTab.garden,
              hideMiddle: true,
              onTap: onTabChange,
            ),
          ),
          Positioned(
            bottom: 30,
            child: _PlantButton(onTap: onPlantTap),
          ),
          const Positioned(
            bottom: 100,
            child: DialogueBubble(
              text: 'What did today bring you, friend?',
              fontSize: 17,
              showTail: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantButton extends StatefulWidget {
  final VoidCallback onTap;
  const _PlantButton({required this.onTap});

  @override
  State<_PlantButton> createState() => _PlantButtonState();
}

class _PlantButtonState extends State<_PlantButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              center: Alignment(-0.4, -0.5),
              colors: [Palette.leafChip, Palette.leafLt, Palette.moss],
              stops: [0, 0.6, 1],
            ),
            border: Border.all(color: Palette.mossDk, width: 2),
            boxShadow: [
              BoxShadow(
                color: Palette.mossDk,
                offset: Offset(0, _pressed ? 2 : 5),
              ),
              BoxShadow(
                color: Palette.scrimMedium,
                offset: Offset(0, _pressed ? 4 : 8),
                blurRadius: 18,
              ),
            ],
          ),
          child: const Center(
            child: Text('✏️', style: TextStyle(fontSize: 26)),
          ),
        ),
      ),
    );
  }
}

/// Rotate ◀ / facing-pill / ▶ row sitting just under the voxel garden grid.
class _GardenRotateControls extends StatelessWidget {
  const _GardenRotateControls({required this.controller});

  final VoxelGridController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RotateChip(
              icon: Icons.rotate_left_rounded,
              onTap: controller.rotateCCW,
            ),
            const SizedBox(width: 14),
            _FacingPill(facing: controller.facing),
            const SizedBox(width: 14),
            _RotateChip(
              icon: Icons.rotate_right_rounded,
              onTap: controller.rotateCW,
            ),
          ],
        );
      },
    );
  }
}

class _RotateChip extends StatefulWidget {
  const _RotateChip({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_RotateChip> createState() => _RotateChipState();
}

class _RotateChipState extends State<_RotateChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Palette.paperHi,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Palette.inkSoft,
              offset: Offset(0, _pressed ? 1 : 3),
            ),
          ],
        ),
        child: Icon(widget.icon, size: 22, color: Palette.mossDk),
      ),
    );
  }
}

/// Pill button used by the rotate-mode bar for Cancel / Confirm. A null
/// [onTap] renders the disabled (dimmed, inert) state — used to gate
/// Confirm while the rotated footprint is invalid. [primary] gives the
/// active accent fill (moss) for Confirm vs. the neutral paper fill.
class _FlatPill extends StatelessWidget {
  const _FlatPill({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final Color fill;
    final Color border;
    final Color text;
    if (!enabled) {
      fill = Palette.paperLo;
      border = Palette.inkLine.withValues(alpha: 0.4);
      text = Palette.inkSoft;
    } else if (primary) {
      fill = Palette.moss;
      border = Palette.mossDk;
      text = Palette.paperHi;
    } else {
      fill = Palette.paperHi;
      border = Palette.inkLine;
      text = Palette.mossDk;
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: 1.5),
          boxShadow: enabled
              ? const [BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3))]
              : null,
        ),
        child: Text(
          label,
          style: AppText.caveat(size: 20, weight: FontWeight.w700, color: text),
        ),
      ),
    );
  }
}

class _FacingPill extends StatelessWidget {
  const _FacingPill({required this.facing});

  final CardinalDir facing;

  String get _label {
    switch (facing) {
      case CardinalDir.north:
        return 'North';
      case CardinalDir.east:
        return 'East';
      case CardinalDir.south:
        return 'South';
      case CardinalDir.west:
        return 'West';
    }
  }

  IconData get _icon {
    switch (facing) {
      case CardinalDir.north:
        return Icons.north_rounded;
      case CardinalDir.east:
        return Icons.east_rounded;
      case CardinalDir.south:
        return Icons.south_rounded;
      case CardinalDir.west:
        return Icons.west_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 16, color: Palette.mossDk),
          const SizedBox(width: 6),
          Text(
            _label,
            style: AppText.caveat(
              size: 20,
              weight: FontWeight.w700,
              color: Palette.mossDk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet shown when the user taps a placed decoration. Mirrors the
/// PlantInfoSheet footer (Move + Unearth) but skips the growth / journal /
/// tend UI since decorations are static.
class _DecorationInfoSheet extends StatelessWidget {
  final DecorationSpecies species;
  final VoidCallback onMove;
  final VoidCallback onRotate;
  final Future<void> Function() onUnearth;

  const _DecorationInfoSheet({
    required this.species,
    required this.onMove,
    required this.onRotate,
    required this.onUnearth,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Palette.cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: Palette.inkLine, width: 1.5)),
          boxShadow: [
            BoxShadow(
              color: Color(0x30000000),
              offset: Offset(0, -6),
              blurRadius: 22,
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6E5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Palette.mossDk.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Center(
                    child: DecorationPreview(decoration: species, size: 40),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    species.displayName,
                    style: AppText.caveat(size: 26),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.paperHi,
                      border: Border.all(color: Palette.inkLine, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.close,
                        size: 18, color: Palette.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _DecorationAction(
                    label: 'Move',
                    icon: Icons.open_with,
                    onTap: () {
                      Navigator.of(context).pop();
                      onMove();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DecorationAction(
                    label: 'Rotate',
                    icon: Icons.rotate_90_degrees_cw,
                    onTap: () {
                      Navigator.of(context).pop();
                      onRotate();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _DecorationAction(
              label: 'Unearth',
              icon: Icons.delete_outline,
              danger: true,
              onTap: () async {
                await onUnearth();
                if (!context.mounted) return;
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DecorationAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool danger;
  final VoidCallback onTap;
  const _DecorationAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? Palette.clayDk : Palette.ink;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: Palette.paperHi,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: danger ? Palette.clayDk : Palette.inkLine,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppText.patrickHand(
                  size: 14, color: color, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
