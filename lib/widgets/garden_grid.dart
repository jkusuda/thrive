import 'package:flutter/material.dart';

import '../core/scoring/tier.dart';
import '../models/entry.dart';
import '../models/placement.dart';
import '../theme/palette.dart';
import 'plant.dart';

/// Payload for drag-and-drop into/around the garden grid.
/// When [existingPlacementId] is non-null this is a move of an already-placed
/// plant; otherwise it's a new placement of [entryId] from inventory.
class PlantDrag {
  final String entryId;
  final QualityTier tier;
  final String? existingPlacementId;

  const PlantDrag({
    required this.entryId,
    required this.tier,
    this.existingPlacementId,
  });
}

class GardenGrid extends StatelessWidget {
  static const int size = 6;

  final List<Placement> placements;
  final Map<String, Entry> entriesById;
  final String? movePendingPlacementId;
  final void Function(PlantDrag drag, int x, int y) onDrop;
  final void Function(Placement placement) onTapPlant;
  final void Function(int x, int y) onTapEmpty;

  const GardenGrid({
    super.key,
    required this.placements,
    required this.entriesById,
    required this.movePendingPlacementId,
    required this.onDrop,
    required this.onTapPlant,
    required this.onTapEmpty,
  });

  Placement? _placementAt(int x, int y) {
    for (final p in placements) {
      if (p.gridX == x && p.gridY == y) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth;
        final cellSize = (side - 2 * (size - 1)) / size;
        return SizedBox(
          width: side,
          height: side,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFB7DAA1), Palette.mossSoft],
              ),
              border: Border.all(color: Palette.mossDk, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2E2A20).withValues(alpha: 0.15),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: size,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
              ),
              itemCount: size * size,
              itemBuilder: (context, idx) {
                final x = idx % size;
                final y = idx ~/ size;
                final placement = _placementAt(x, y);
                return _Cell(
                  cellSize: cellSize,
                  x: x,
                  y: y,
                  placement: placement,
                  entry: placement == null
                      ? null
                      : entriesById[placement.sourceEntryId],
                  movePending:
                      movePendingPlacementId != null && placement == null,
                  onDrop: onDrop,
                  onTapPlant: onTapPlant,
                  onTapEmpty: onTapEmpty,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  final double cellSize;
  final int x;
  final int y;
  final Placement? placement;
  final Entry? entry;
  final bool movePending;
  final void Function(PlantDrag drag, int x, int y) onDrop;
  final void Function(Placement placement) onTapPlant;
  final void Function(int x, int y) onTapEmpty;

  const _Cell({
    required this.cellSize,
    required this.x,
    required this.y,
    required this.placement,
    required this.entry,
    required this.movePending,
    required this.onDrop,
    required this.onTapPlant,
    required this.onTapEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlantDrag>(
      onWillAcceptWithDetails: (_) => placement == null,
      onAcceptWithDetails: (details) => onDrop(details.data, x, y),
      builder: (context, candidate, _) {
        final highlight = candidate.isNotEmpty && placement == null;
        return GestureDetector(
          onTap: () {
            if (placement != null) {
              onTapPlant(placement!);
            } else {
              onTapEmpty(x, y);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: highlight
                  ? Palette.leafChip.withValues(alpha: 0.55)
                  : (movePending
                      ? Palette.leafChip.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.08)),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: highlight
                    ? Palette.mossDk
                    : Palette.mossDk.withValues(alpha: 0.18),
                width: highlight ? 1.4 : 0.8,
              ),
            ),
            child: placement == null
                ? null
                : _PlacedPlant(
                    placement: placement!,
                    entry: entry,
                    cellSize: cellSize,
                  ),
          ),
        );
      },
    );
  }
}

class _PlacedPlant extends StatelessWidget {
  final Placement placement;
  final Entry? entry;
  final double cellSize;

  const _PlacedPlant({
    required this.placement,
    required this.entry,
    required this.cellSize,
  });

  @override
  Widget build(BuildContext context) {
    final tier = entry?.qualityTier ?? QualityTier.sprout;
    final kind = tierToPlantKind(tier);
    final glyph = Plant(kind: kind, size: cellSize * 0.9);

    final feedback = Material(
      color: Colors.transparent,
      child: Opacity(
        opacity: 0.92,
        child: Plant(kind: kind, size: cellSize * 1.15),
      ),
    );

    return LongPressDraggable<PlantDrag>(
      data: PlantDrag(
        entryId: placement.sourceEntryId,
        tier: tier,
        existingPlacementId: placement.id,
      ),
      feedback: feedback,
      childWhenDragging: Opacity(opacity: 0.25, child: glyph),
      child: glyph,
    );
  }
}
