import 'package:flutter/material.dart';

import '../../core/decorations/inventory_view.dart';
import '../../core/inventory_view.dart';
import '../../core/scoring/tier.dart';
import '../../models/decoration_item.dart';
import '../../models/entry.dart';
import '../../theme/palette.dart';
import '../../theme/text_styles.dart';
import '../common/close_button.dart';
import '../common/plant_preview.dart';
import '../common/tier_marker.dart';

enum _InventoryTab { plants, decorations }

class InventoryPanel extends StatefulWidget {
  final List<InventoryPlantGroup> plantGroups;
  final List<InventoryDecorationGroup> decorationGroups;
  final Set<String> placedEntryIds;
  final VoidCallback onClose;

  /// Long-pressed a plant card with an available unplaced entry — parent
  /// enters placing mode for [entry] (whose tier is
  /// [InventoryPlantGroup.tier]). The gesture continues with a drag onto
  /// the grid; release commits or cancels.
  final void Function(InventoryPlantGroup group, Entry entry)? onPlantHoldStart;

  /// Long-pressed a decoration card with at least one unplaced copy —
  /// parent enters placing mode for [item] (the oldest unplaced copy of
  /// the species, see [InventoryDecorationGroup.next]).
  final void Function(InventoryDecorationGroup group, DecorationItem item)?
      onDecorationHoldStart;

  const InventoryPanel({
    super.key,
    required this.plantGroups,
    required this.decorationGroups,
    required this.placedEntryIds,
    required this.onClose,
    this.onPlantHoldStart,
    this.onDecorationHoldStart,
  });

  @override
  State<InventoryPanel> createState() => _InventoryPanelState();
}

class _InventoryPanelState extends State<InventoryPanel> {
  _InventoryTab _tab = _InventoryTab.plants;

  int get _totalPlants =>
      widget.plantGroups.fold<int>(0, (sum, g) => sum + g.total);

  int get _totalDecorations =>
      widget.decorationGroups.fold<int>(0, (sum, g) => sum + g.count);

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
              Text('Inventory',
                  style: AppText.caveat(
                    size: 24,
                    weight: FontWeight.w700,
                    color: Palette.mossDk,
                  )),
              const Spacer(),
              CircleCloseButton(onTap: widget.onClose),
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
                count: _totalDecorations,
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
                    groups: widget.plantGroups,
                    placedEntryIds: widget.placedEntryIds,
                    onPlantHoldStart: widget.onPlantHoldStart,
                  )
                : _DecorationsBody(
                    key: const ValueKey('decorations'),
                    groups: widget.decorationGroups,
                    onDecorationHoldStart: widget.onDecorationHoldStart,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PlantsBody extends StatefulWidget {
  final List<InventoryPlantGroup> groups;
  final Set<String> placedEntryIds;
  final void Function(InventoryPlantGroup group, Entry entry)? onPlantHoldStart;

  const _PlantsBody({
    super.key,
    required this.groups,
    required this.placedEntryIds,
    required this.onPlantHoldStart,
  });

  @override
  State<_PlantsBody> createState() => _PlantsBodyState();
}

class _PlantsBodyState extends State<_PlantsBody> {
  QualityTier? _tierFilter;

  int _countForTier(QualityTier t) =>
      widget.groups.where((g) => g.tier == t).length;

  @override
  Widget build(BuildContext context) {
    if (widget.groups.isEmpty) {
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

    final filtered = _tierFilter == null
        ? widget.groups
        : widget.groups.where((g) => g.tier == _tierFilter).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < QualityTier.values.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _TierChip(
                tier: QualityTier.values[i],
                isSelected: _tierFilter == QualityTier.values[i],
                count: _countForTier(QualityTier.values[i]),
                onTap: () => setState(() {
                  _tierFilter = _tierFilter == QualityTier.values[i]
                      ? null
                      : QualityTier.values[i];
                }),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                'No ${_tierFilter!.name} plants yet.',
                style: AppText.patrickHand(size: 14, color: Palette.inkSoft),
              ),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: filtered.length,
              itemBuilder: (context, i) => _PlantCard(
                group: filtered[i],
                placedEntryIds: widget.placedEntryIds,
                onPlantHoldStart: widget.onPlantHoldStart,
              ),
            ),
          ),
      ],
    );
  }
}

class _DecorationsBody extends StatelessWidget {
  final List<InventoryDecorationGroup> groups;
  final void Function(InventoryDecorationGroup group, DecorationItem item)?
      onDecorationHoldStart;

  const _DecorationsBody({
    super.key,
    required this.groups,
    required this.onDecorationHoldStart,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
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
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 240),
      child: GridView.builder(
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.92,
        ),
        itemCount: groups.length,
        itemBuilder: (context, i) => _DecorationCard(
          group: groups[i],
          onHoldStart: onDecorationHoldStart,
        ),
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  final QualityTier tier;
  final bool isSelected;
  final int count;
  final VoidCallback onTap;

  const _TierChip({
    required this.tier,
    required this.isSelected,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label =
        '${tier.name[0].toUpperCase()}${tier.name.substring(1)}';
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? tierMarkerColor(tier) : Palette.paperLo,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Palette.inkLine : Palette.inkBone,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppText.patrickHand(
                size: 12,
                color: Palette.ink,
                weight: FontWeight.w700,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: AppText.nunito(
                  size: 10,
                  color: Palette.ink2,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ],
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
  final void Function(InventoryPlantGroup group, Entry entry)? onPlantHoldStart;

  const _PlantCard({
    required this.group,
    required this.placedEntryIds,
    required this.onPlantHoldStart,
  });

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
              child: PlantPreview(
                species: group.species,
                fallbackTier: group.tier,
                size: 64,
              ),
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
            top: 6,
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => onPlantHoldStart?.call(group, next),
      child: cardWithBadges,
    );
  }
}

class _DecorationCard extends StatelessWidget {
  final InventoryDecorationGroup group;
  final void Function(InventoryDecorationGroup group, DecorationItem item)?
      onHoldStart;

  const _DecorationCard({
    required this.group,
    required this.onHoldStart,
  });

  @override
  Widget build(BuildContext context) {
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
              child: DecorationPreview(
                decoration: group.species,
                size: 64,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            group.species.displayName,
            style: AppText.patrickHand(size: 13, color: Palette.ink),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    final stacked = Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        if (group.count > 1)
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
                '×${group.count}',
                style: AppText.nunito(
                  size: 10,
                  color: Palette.ink,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => onHoldStart?.call(group, group.next),
      child: stacked,
    );
  }
}
