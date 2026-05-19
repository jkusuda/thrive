import 'package:flutter/material.dart';

import '../core/inventory_view.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import 'garden_grid.dart';
import 'plant.dart';

enum _InventoryTab { plants, decorations }

class InventoryPanel extends StatefulWidget {
  final List<InventoryPlantGroup> groups;
  final Set<String> placedEntryIds;
  final VoidCallback onClose;

  const InventoryPanel({
    super.key,
    required this.groups,
    required this.placedEntryIds,
    required this.onClose,
  });

  @override
  State<InventoryPanel> createState() => _InventoryPanelState();
}

class _InventoryPanelState extends State<InventoryPanel> {
  _InventoryTab _tab = _InventoryTab.plants;

  int get _totalPlants =>
      widget.groups.fold<int>(0, (sum, g) => sum + g.total);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.paperHi, Palette.cream],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: [
          const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 4)),
          BoxShadow(
            color: Palette.scrimMedium,
            offset: const Offset(0, 10),
            blurRadius: 24,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('My basket',
                  style: AppText.caveat(
                    size: 24,
                    weight: FontWeight.w700,
                    color: Palette.mossDk,
                  )),
              const SizedBox(width: 6),
              const Text('🌿', style: TextStyle(fontSize: 16)),
              const Spacer(),
              _CloseButton(onTap: widget.onClose),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _TabHeader(
                label: 'Plants',
                count: _totalPlants,
                active: _tab == _InventoryTab.plants,
                onTap: () => setState(() => _tab = _InventoryTab.plants),
              ),
              const SizedBox(width: 8),
              _TabHeader(
                label: 'Decorations',
                count: 0,
                active: _tab == _InventoryTab.decorations,
                onTap: () => setState(() => _tab = _InventoryTab.decorations),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) =>
                FadeTransition(opacity: a, child: c),
            child: _tab == _InventoryTab.plants
                ? _PlantsBody(
                    key: const ValueKey('plants'),
                    groups: widget.groups,
                    placedEntryIds: widget.placedEntryIds,
                  )
                : const _DecorationsBody(key: ValueKey('decorations')),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CloseButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.paperHi,
          border: Border.all(color: Palette.inkLine, width: 1.2),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.close,
          size: 18,
          color: Palette.mossDk,
        ),
      ),
    );
  }
}

class _PlantsBody extends StatelessWidget {
  final List<InventoryPlantGroup> groups;
  final Set<String> placedEntryIds;

  const _PlantsBody({
    super.key,
    required this.groups,
    required this.placedEntryIds,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'No plants yet — write your first gratitude.',
            style: AppText.patrickHand(size: 14, color: Palette.inkSoft),
          ),
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 260),
      child: GridView.builder(
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.92,
        ),
        itemCount: groups.length,
        itemBuilder: (context, i) => _PlantCard(
          group: groups[i],
          placedEntryIds: placedEntryIds,
        ),
      ),
    );
  }
}

class _DecorationsBody extends StatelessWidget {
  const _DecorationsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          'No decorations yet — visit the shop to buy some.',
          style: AppText.patrickHand(size: 14, color: Palette.inkSoft),
        ),
      ),
    );
  }
}

class _TabHeader extends StatelessWidget {
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  const _TabHeader({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Palette.paperHi : Palette.paperLo,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? Palette.inkLine : Palette.inkBone,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppText.patrickHand(
                size: 14,
                color: active ? Palette.ink : Palette.ink2,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(
                color: active ? Palette.leafChip : Palette.paperEdge,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: active ? Palette.moss : Palette.inkBone,
                  width: 1,
                ),
              ),
              child: Text(
                '$count',
                style: AppText.nunito(
                  size: 11,
                  color: active ? Palette.mossDk : Palette.ink2,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlantCard extends StatelessWidget {
  final InventoryPlantGroup group;
  final Set<String> placedEntryIds;

  const _PlantCard({required this.group, required this.placedEntryIds});

  @override
  Widget build(BuildContext context) {
    final allPlaced = group.allPlaced;
    final next = group.nextUnplaced(placedEntryIds);

    final card = Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Palette.mossDk.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Plant(kind: group.kind, size: 64),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            group.displayName,
            style: AppText.patrickHand(size: 13, color: Palette.ink),
          ),
        ],
      ),
    );

    final cardWithBadges = Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(opacity: allPlaced ? 0.55 : 1.0, child: card),
        Positioned(
          top: 6,
          right: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: Palette.paperHi,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Palette.inkLine, width: 1),
            ),
            child: Text(
              '×${group.total}',
              style: AppText.nunito(
                size: 10,
                color: Palette.ink,
                weight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (group.placedCount > 0)
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: Palette.leafChip,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Palette.moss, width: 1),
              ),
              child: Text(
                allPlaced ? 'planted' : '${group.placedCount} planted',
                style: AppText.patrickHand(
                  size: 10,
                  color: Palette.mossDk,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );

    if (allPlaced || next == null) return cardWithBadges;

    final drag = PlantDrag(entryId: next.id, tier: group.tier);
    return LongPressDraggable<PlantDrag>(
      data: drag,
      delay: const Duration(milliseconds: 120),
      feedback: Material(
        color: Colors.transparent,
        child: Plant(kind: group.kind, size: 80),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: cardWithBadges),
      child: cardWithBadges,
    );
  }
}
