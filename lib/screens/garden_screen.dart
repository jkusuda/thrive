import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/inventory_view.dart';
import '../core/plants/plant_species.dart';
import '../models/entry.dart';
import '../models/placement.dart';
import '../providers/entries_provider.dart';
import '../providers/lighting_provider.dart';
import '../providers/placements_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../core/scoring/tier.dart';
import '../widgets/debug/time_of_day_controls.dart';
import '../widgets/garden/dialogue_bubble.dart';
import '../widgets/garden/gear_pill.dart';
import '../widgets/garden/inventory_fab.dart';
import '../widgets/garden/inventory_panel.dart';
import '../widgets/garden/plant_info_sheet.dart';
import '../widgets/common/seed_pill.dart';
import '../widgets/common/sky_scene.dart';
import '../widgets/common/tab_bar.dart';
import '../widgets/garden/voxel_grid.dart';
import 'entry_screen.dart';
import 'seeds_screen.dart';
import 'settings_screen.dart';

class GardenScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;
  const GardenScreen({super.key, required this.onTabChange});

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

/// Active "place this plant" gesture, set when the user taps a card in the
/// inventory panel. Held by [_GardenScreenState] until the user commits the
/// placement, cancels, or releases off-grid.
class _PlacingPlant {
  final String entryId;
  final QualityTier tier;
  final String? speciesId;
  const _PlacingPlant({
    required this.entryId,
    required this.tier,
    required this.speciesId,
  });
}

// Garden grid dimensions. Must match the `rows`/`cols` defaults passed to
// `VoxelGrid` below — they're hardcoded here so the placing-mode anchor
// clamp can run without reaching into the controller.
const int _kGridRows = 6;
const int _kGridCols = 6;

class _GardenScreenState extends State<GardenScreen> {
  bool _inventoryOpen = false;
  String? _movePendingPlacementId;
  final VoxelGridController _voxelCtrl = VoxelGridController();

  // Hold-and-drag placing state. `_hoverCell` is the cell under the
  // finger right now (drives the in-grid ghost + tile highlights).
  _PlacingPlant? _placingPlant;
  GridCell? _hoverCell;
  final GlobalKey _voxelKey = GlobalKey();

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
      builder: (_) => const SeedsSheet(),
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

  Future<void> _handleEmptyTap(int x, int y) async {
    final pending = _movePendingPlacementId;
    if (pending == null) return;
    final placements = context.read<PlacementsProvider>();
    final placement =
        placements.placements.firstWhere((p) => p.id == pending);
    final entriesById = _entriesByIdSnapshot();
    final species = _resolvePlacementSpecies(placement, entriesById);
    if (species == null) return;
    final speciesOf = _speciesResolver(entriesById);
    if (!placements.isFootprintInBounds(
      x,
      y,
      species,
      rows: _kGridRows,
      cols: _kGridCols,
    )) {
      return;
    }
    setState(() => _movePendingPlacementId = null);
    await placements.move(
      id: pending,
      gridX: x,
      gridY: y,
      species: species,
      speciesOf: speciesOf,
    );
  }

  Map<String, Entry> _entriesByIdSnapshot() {
    final entries = context.read<EntriesProvider>().entries;
    return {for (final e in entries) e.id: e};
  }

  PlantSpecies? _resolvePlacementSpecies(
    Placement p,
    Map<String, Entry> entriesById,
  ) =>
      speciesById(entriesById[p.sourceEntryId]?.plantSpeciesId);

  SpeciesResolver _speciesResolver(Map<String, Entry> entriesById) =>
      (p) => _resolvePlacementSpecies(p, entriesById);

  void _enterPlacingMode(
    QualityTier tier,
    String entryId, {
    String? speciesId,
  }) {
    setState(() {
      _placingPlant = _PlacingPlant(
        entryId: entryId,
        tier: tier,
        speciesId: speciesId,
      );
      _inventoryOpen = false;
      _hoverCell = null;
      // Cancel any in-flight move so the two modes don't fight.
      _movePendingPlacementId = null;
    });
  }

  Future<void> _commitPlacement(_PlacingPlant placing, GridCell hover) async {
    final entriesById = _entriesByIdSnapshot();
    final species = speciesById(placing.speciesId) ??
        speciesById(entriesById[placing.entryId]?.plantSpeciesId);
    setState(() {
      _placingPlant = null;
      _hoverCell = null;
    });
    if (species == null) return;
    // The user's finger is on `hover`; treat that as the footprint center
    // and derive the min-corner anchor. Clamp so the footprint stays on
    // the 6×6 grid (the ghost preview already enforced this clamp, so the
    // commit lands where the user saw the outline).
    final placements = context.read<PlacementsProvider>();
    int anchorX = hover.gx - (species.cellWidth - 1) ~/ 2;
    int anchorY = hover.gy - (species.cellDepth - 1) ~/ 2;
    anchorX = anchorX.clamp(0, _kGridCols - species.cellWidth);
    anchorY = anchorY.clamp(0, _kGridRows - species.cellDepth);
    final speciesOf = _speciesResolver(entriesById);
    if (!placements.isFootprintInBounds(
      anchorX,
      anchorY,
      species,
      rows: _kGridRows,
      cols: _kGridCols,
    )) {
      return;
    }
    if (!placements.isFootprintFree(anchorX, anchorY, species, speciesOf)) {
      return;
    }
    await placements.place(
      entryId: placing.entryId,
      gridX: anchorX,
      gridY: anchorY,
      species: species,
      speciesOf: speciesOf,
    );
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
    if (_placingPlant == null) return;
    setState(() {
      _hoverCell = _pickFromGlobal(e.position);
    });
  }

  void _onPlacingPointerUp(PointerUpEvent e) {
    final placing = _placingPlant;
    if (placing == null) return;
    final cell = _pickFromGlobal(e.position) ?? _hoverCell;
    if (cell != null) {
      _commitPlacement(placing, cell);
    } else {
      setState(() {
        _placingPlant = null;
        _hoverCell = null;
      });
    }
  }

  void _onPlacingPointerCancel(PointerCancelEvent e) {
    setState(() {
      _placingPlant = null;
      _hoverCell = null;
    });
  }

  void _openPlantInfo(Placement placement, Map<String, Entry> entriesById) {
    final entry = entriesById[placement.sourceEntryId];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x6A2E2A20),
      useSafeArea: true,
      builder: (_) => PlantInfoSheet(
        placement: placement,
        entry: entry,
        onMove: () => setState(() => _movePendingPlacementId = placement.id),
        onTend: _openEntryModal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<EntriesProvider>().entries;
    final placements = context.watch<PlacementsProvider>().placements;
    final placedEntryIds = {for (final p in placements) p.sourceEntryId};
    final groups = groupPlantsForInventory(entries, placedEntryIds);
    final entriesById = {for (final e in entries) e.id: e};
    final lightTint = context.watch<LightingProvider>().state.lightTint;

    // Layout math for the extended-upward grid viewport: the iso square
    // stays anchored at its original screen Y (170 → 170 + screenWidth)
    // so the rotate controls and bottom dock don't shift. The widget
    // itself extends UP to the safe-area top, giving tall plants extra
    // render space above the iso plane (palm fronds, sunflowers etc.).
    final mq = MediaQuery.of(context);
    final safeTop = mq.padding.top;
    final screenWidth = mq.size.width;
    const double gridTopOld = 170.0;
    final double extraTop = (gridTopOld - safeTop).clamp(0.0, double.infinity);
    final double widgetHeight = screenWidth + extraTop;

    return Listener(
      behavior: HitTestBehavior.translucent,
      // Screen-level pointer capture is only active during the
      // hold-and-drag-to-place gesture. Outside placing mode it's a no-op
      // and child gesture detectors (tabs, modals, taps on the grid) own
      // their own input. The Listener never participates in the gesture
      // arena, so it doesn't fight the inventory card's LongPressStart
      // recognizer that *enters* placing mode.
      onPointerMove: _placingPlant != null ? _onPlacingPointerMove : null,
      onPointerUp: _placingPlant != null ? _onPlacingPointerUp : null,
      onPointerCancel:
          _placingPlant != null ? _onPlacingPointerCancel : null,
      child: Stack(
        children: [
          const SkyScene(),

        // 6×6 voxel garden grid. Painted BEFORE the seed/gear/caption pills
        // so those UI chips overlay on top of the extended render area.
        // The widget extends from the safe-area top down to where the iso
        // square's bottom would sit normally; the iso grid renders in the
        // bottom (screenWidth × screenWidth) portion via an off-center
        // perspective shift inside VoxelGrid. Pointer events that drive
        // placing-mode hover/commit are captured by the screen-level
        // Listener wrapping this whole Stack — see the build's root above.
        // The grid itself owns taps for moves and plant-info opens.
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
              entriesById: entriesById,
              onTapCell:
                  _placingPlant == null ? _handleEmptyTap : null,
              onTapPlacement: _placingPlant == null
                  ? (p) => _openPlantInfo(p, entriesById)
                  : null,
              hoverCell: _hoverCell,
              placingTier: _placingPlant?.tier,
              placingSpeciesId: _placingPlant?.speciesId,
              lightTint: lightTint,
              groundSquareSide: screenWidth,
            ),
          ),
        ),

        // Rotate controls + debug bar — pinned just below where the iso
        // square bottoms out, so they stay in the same screen position they
        // had before the grid was extended upward.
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

        // Top-left: seeds counter (swapped from top-right)
        Positioned(
          top: 72,
          left: 18,
          child: GestureDetector(
            onTap: _openSeeds,
            child: const SeedPill(),
          ),
        ),

        // Top-right: settings gear (swapped from top-left)
        Positioned(
          top: 72,
          right: 18,
          child: GestureDetector(
            onTap: _openSettings,
            child: const GearPill(),
          ),
        ),

        // Caption pill — slim dialogue-bubble styling (paperHi + inkLine
        // border, like the speech bubble but without the tail and with
        // half the vertical padding).
        //   placing → "Drop on a cell to plant"
        //   moving  → "Tap a cell to move"
        //   idle    → today's day of week
        Positioned(
          top: 120,
          left: 0,
          right: 0,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Palette.paperHi,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Palette.inkLine, width: 1.5),
                  ),
                  child: Text(
                    _placingPlant != null
                        ? 'Drop on a cell to plant'
                        : _movePendingPlacementId != null
                            ? 'Tap a cell to move'
                            : DateFormat('EEEE').format(DateTime.now()),
                    style: AppText.caveat(
                      size: 20,
                      weight: FontWeight.w700,
                      color: Palette.mossDk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Inventory overlay — slides up above the inventory FAB. Hidden in
        // placing mode (the user already picked a plant).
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
                  groups: groups,
                  placedEntryIds: placedEntryIds,
                  onClose: () => setState(() => _inventoryOpen = false),
                  onPlantHoldStart: (group, entry) => _enterPlacingMode(
                    group.tier,
                    entry.id,
                    speciesId: entry.plantSpeciesId,
                  ),
                ),
              ),
            ),
          ),
        ),

        // (No 2D finger-follower — the in-grid ghost is the species'
        // real model and reads the user's intent directly.)

        // (No cancel pill — release-off-grid is the implicit cancel for
        // the hold-and-drag placing gesture.)

        // Inventory FAB — bottom-left, symmetric corner spacing
        // (left-to-bezel ≈ FAB-bottom-to-navbar-top).
        Positioned(
          left: 20,
          bottom: 82,
          child: InventoryFab(
            count: entries.length,
            isOpen: _inventoryOpen,
            onTap: () => setState(() => _inventoryOpen = !_inventoryOpen),
          ),
        ),

        // Bottom dock: speech bubble + raised plant button + tab bar
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _BottomDock(
            onTabChange: widget.onTabChange,
            onPlantTap: _openEntryModal,
          ),
        ),

        ],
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
            child: Text('🌱', style: TextStyle(fontSize: 28)),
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
