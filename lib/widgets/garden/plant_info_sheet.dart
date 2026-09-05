import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/plants/plant_species.dart';
import '../../core/scoring/tier.dart';
import '../../models/entry.dart';
import '../../models/placement.dart';
import '../../providers/placements_provider.dart';
import '../../theme/palette.dart';
import '../../theme/text_styles.dart';
import '../common/close_button.dart';
import '../common/plant_preview.dart';



class PlantInfoSheet extends StatefulWidget {
  final Placement placement;
  final Entry? entry;

  /// Called when the user taps "Move". Parent enters move mode for this
  /// placement; the sheet closes via Navigator.pop.
  final VoidCallback onMove;

  /// Called when the user taps "Rotate". Parent enters rotate mode for
  /// this placement; the sheet closes via Navigator.pop first.
  final VoidCallback onRotate;

  /// Called when the user taps "Tend". Parent opens the journal entry
  /// composer; the sheet closes via Navigator.pop.
  final VoidCallback onTend;

  const PlantInfoSheet({
    super.key,
    required this.placement,
    required this.entry,
    required this.onMove,
    required this.onRotate,
    required this.onTend,
  });

  @override
  State<PlantInfoSheet> createState() => _PlantInfoSheetState();
}

class _PlantInfoSheetState extends State<PlantInfoSheet> {
  bool _expanded = false;

  String _ago(DateTime now, DateTime then) {
    final d = now.difference(then);
    if (d.inDays > 0) {
      final hours = d.inHours - d.inDays * 24;
      return '${d.inDays}d ${hours}h ago';
    }
    if (d.inHours > 0) return '${d.inHours}h ago';
    return '${d.inMinutes}m ago';
  }

  String _remaining(Duration d) {
    if (d == Duration.zero) return 'fully bloomed';
    if (d.inDays > 0) {
      final hours = d.inHours - d.inDays * 24;
      return '${d.inDays}d ${hours}h';
    }
    if (d.inHours > 0) return '${d.inHours}h';
    return '${d.inMinutes}m';
  }

  String _stageLabel(GrowthStage s) => switch (s) {
        GrowthStage.seed => 'seed',
        GrowthStage.sprout => 'sprout',
        GrowthStage.bud => 'bud',
        GrowthStage.bloom => 'bloom',
      };

  @override
  Widget build(BuildContext context) {
    final placement = widget.placement;
    final entry = widget.entry;
    final tier = entry?.qualityTier ?? QualityTier.common;
    final now = DateTime.now();
    final stage = placement.stageAt(now);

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
            _Header(
              tier: tier,
              species: speciesById(widget.entry?.plantSpeciesId),
              title: _titleFor(tier),
              subtitle:
                  'planted ${DateFormat('EEE').format(placement.placedAt)} · ${_ago(now, placement.placedAt)}',
            ),
            const SizedBox(height: 14),
            if (entry != null)
              _JournalCard(
                entry: entry,
                expanded: _expanded,
                onToggle: () => setState(() => _expanded = !_expanded),
              ),
            const SizedBox(height: 14),
            _GrowthBar(
              stage: stage,
              caption: stage == GrowthStage.bloom
                  ? 'fully bloomed'
                  : 'blooms in ${_remaining(placement.timeToNextStage(now))}',
              stageLabel: _stageLabel(stage),
            ),
            const SizedBox(height: 14),
            _TendRow(
              onTend: () {
                Navigator.of(context).pop();
                widget.onTend();
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'Move',
                    icon: Icons.open_with,
                    onTap: () {
                      Navigator.of(context).pop();
                      widget.onMove();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    label: 'Rotate',
                    icon: Icons.rotate_90_degrees_cw,
                    onTap: () {
                      Navigator.of(context).pop();
                      widget.onRotate();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _ActionButton(
              label: 'Unearth',
              icon: Icons.delete_outline,
              danger: true,
              onTap: () async {
                await context.read<PlacementsProvider>().remove(placement.id);
                if (!context.mounted) return;
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  // Title pulls from the assigned species when available, falling back to
  // the rarity word. Once Phase 2 ships real species names (e.g. "Rose"),
  // every entry will use the species path; the tier fallback only triggers
  // for the synthetic entryless preview at the top of this widget.
  String _titleFor(QualityTier tier) {
    final species = speciesById(widget.entry?.plantSpeciesId);
    if (species != null) return species.displayName;
    final word = tierDisplayName(tier);
    return '${word[0].toUpperCase()}${word.substring(1)}';
  }
}

class _Header extends StatelessWidget {
  final QualityTier tier;
  final PlantSpecies? species;
  final String title;
  final String subtitle;

  const _Header({
    required this.tier,
    required this.species,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6E5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Palette.mossDk.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Center(
            child: PlantPreview(
              species: species,
              fallbackTier: tier,
              size: 40,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.caveat(size: 26)),
              Text(subtitle,
                  style:
                      AppText.patrickHand(size: 12, color: Palette.inkSoft)),
            ],
          ),
        ),
        CircleCloseButton(onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}

class _JournalCard extends StatelessWidget {
  final Entry entry;
  final bool expanded;
  final VoidCallback onToggle;

  const _JournalCard({
    required this.entry,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final text = entry.text;
    final preview = (!expanded && text.length > 140)
        ? '${text.substring(0, 140).trimRight()}…'
        : text;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Palette.mossDk.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('FROM YOUR JOURNAL',
              style: AppText.patrickHand(
                  size: 11, color: Palette.inkSoft, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            '"$preview"',
            style: AppText.caveat(size: 18, color: Palette.ink),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('EEE · MMM d').format(entry.createdAt),
                style: AppText.patrickHand(size: 12, color: Palette.inkSoft),
              ),
              if (text.length > 140)
                GestureDetector(
                  onTap: onToggle,
                  child: Text(
                    expanded ? 'show less ←' : 'read full →',
                    style: AppText.patrickHand(
                      size: 12,
                      color: Palette.mossDk,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GrowthBar extends StatelessWidget {
  final GrowthStage stage;
  final String caption;
  final String stageLabel;

  const _GrowthBar({
    required this.stage,
    required this.caption,
    required this.stageLabel,
  });

  @override
  Widget build(BuildContext context) {
    final filled = stage.index + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Growing · $stageLabel of bloom',
                style: AppText.patrickHand(size: 13, color: Palette.ink)),
            Text(caption,
                style:
                    AppText.patrickHand(size: 12, color: Palette.inkSoft)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(4, (i) {
            final isOn = i < filled;
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
                height: 8,
                decoration: BoxDecoration(
                  color: isOn ? Palette.moss : Palette.paperLo,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isOn
                        ? Palette.mossDk
                        : Palette.inkLine.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: const [
            Expanded(child: _StageLabel('seed')),
            Expanded(child: _StageLabel('sprout')),
            Expanded(child: _StageLabel('bud')),
            Expanded(child: _StageLabel('bloom')),
          ],
        ),
      ],
    );
  }
}

class _StageLabel extends StatelessWidget {
  final String text;
  const _StageLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.patrickHand(size: 10, color: Palette.inkSoft),
    );
  }
}

class _TendRow extends StatelessWidget {
  final VoidCallback onTend;

  const _TendRow({required this.onTend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Palette.mossDk.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Write an entry  →  grow your garden',
                  style: AppText.patrickHand(
                      size: 13,
                      color: Palette.ink,
                      weight: FontWeight.w700),
                ),
                Text(
                  'new entries nudge growth',
                  style: AppText.patrickHand(
                      size: 11, color: Palette.inkSoft),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTend,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Palette.moss,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Palette.mossDk, width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Palette.mossDk, offset: Offset(0, 2)),
                ],
              ),
              child: Text(
                'Tend',
                style: AppText.patrickHand(
                  size: 14,
                  color: Palette.paperHi,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool danger;
  final VoidCallback onTap;

  const _ActionButton({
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
