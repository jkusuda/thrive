import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/inventory_view.dart';
import '../models/entry.dart';
import '../models/placement.dart';
import '../providers/entries_provider.dart';
import '../providers/placements_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/dialogue_bubble.dart';
import '../widgets/garden_grid.dart';
import '../widgets/gear_pill.dart';
import '../widgets/home_indicator.dart';
import '../widgets/inventory_fab.dart';
import '../widgets/inventory_panel.dart';
import '../widgets/plant.dart';
import '../widgets/plant_info_sheet.dart';
import '../widgets/seed_pill.dart';
import '../widgets/sky_scene.dart';
import '../widgets/tab_bar.dart';
import 'entry_screen.dart';
import 'seeds_screen.dart';
import 'settings_screen.dart';

class GardenScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;
  const GardenScreen({super.key, required this.onTabChange});

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  bool _inventoryOpen = false;
  String? _movePendingPlacementId;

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

  Future<void> _handleDrop(PlantDrag drag, int x, int y) async {
    final placements = context.read<PlacementsProvider>();
    if (drag.existingPlacementId != null) {
      await placements.move(
        id: drag.existingPlacementId!,
        gridX: x,
        gridY: y,
      );
    } else {
      await placements.place(entryId: drag.entryId, gridX: x, gridY: y);
    }
  }

  Future<void> _handleEmptyTap(int x, int y) async {
    final pending = _movePendingPlacementId;
    if (pending == null) return;
    final placements = context.read<PlacementsProvider>();
    setState(() => _movePendingPlacementId = null);
    await placements.move(id: pending, gridX: x, gridY: y);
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<EntriesProvider>().entries;
    final placements = context.watch<PlacementsProvider>().placements;
    final placedEntryIds = {for (final p in placements) p.sourceEntryId};
    final entriesById = {for (final e in entries) e.id: e};
    final groups = groupPlantsForInventory(entries, placedEntryIds);

    return Stack(
      children: [
        const SkyScene(),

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

        // Day caption
        Positioned(
          top: 120,
          left: 0,
          right: 0,
          child: Center(
            child: Text(
              _movePendingPlacementId == null
                  ? DateFormat('EEEE').format(DateTime.now())
                  : 'Tap a cell to move',
              style: AppText.caveat(
                size: 22,
                weight: FontWeight.w700,
                color: Palette.mossDk,
              ),
            ),
          ),
        ),

        // 6x6 garden grid
        Positioned(
          top: 170,
          left: 24,
          right: 24,
          child: GardenGrid(
            placements: placements,
            entriesById: entriesById,
            movePendingPlacementId: _movePendingPlacementId,
            onDrop: (drag, x, y) {
              _handleDrop(drag, x, y);
            },
            onTapPlant: (placement) =>
                _openPlantInfo(placement, entriesById),
            onTapEmpty: (x, y) {
              _handleEmptyTap(x, y);
            },
          ),
        ),

        // Inventory overlay — slides up above the inventory FAB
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
                ),
              ),
            ),
          ),
        ),

        // Inventory FAB — bottom-left, just above the navbar
        Positioned(
          left: 20,
          bottom: 100,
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
            child: Column(
              children: [
                BottomTabBar(
                  active: AppTab.garden,
                  hideMiddle: true,
                  onTap: onTabChange,
                ),
                const HomeIndicator(),
              ],
            ),
          ),

          Positioned(
            bottom: 60,
            child: _PlantButton(onTap: onPlantTap),
          ),

          const Positioned(
            bottom: 130,
            child: DialogueBubble(
              text: 'What did today bring you, friend?',
              fontSize: 17,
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
          child: Center(
            child: SizedBox(
              width: 42,
              height: 42,
              child: CustomPaint(painter: _RaisedPlantPainter()),
            ),
          ),
        ),
      ),
    );
  }
}

class _RaisedPlantPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    drawPlant(
      canvas,
      cx: size.width / 2,
      cy: size.height * 0.82,
      kind: PlantKind.sprout,
      scale: 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _RaisedPlantPainter old) => false;
}
