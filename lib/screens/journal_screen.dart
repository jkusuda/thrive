import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/scoring/tier.dart';
import '../models/entry.dart';
import '../providers/entries_provider.dart';
import '../providers/placements_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/gear_pill.dart';
import '../widgets/home_indicator.dart';
import '../widgets/mini_plant.dart';
import '../widgets/tab_bar.dart';

class JournalScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;
  const JournalScreen({super.key, required this.onTabChange});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  late DateTime _viewedMonth;
  int? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _viewedMonth = DateTime(now.year, now.month);
    _selectedDay = now.day;
  }

  void _stepMonth(int delta) {
    setState(() {
      _viewedMonth = DateTime(_viewedMonth.year, _viewedMonth.month + delta);
      _selectedDay = null;
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _viewedMonth = DateTime(now.year, now.month);
      _selectedDay = now.day;
    });
  }

  void _selectDay(int day) {
    setState(() => _selectedDay = day);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final entries = context.watch<EntriesProvider>().entries;
    final placedEntryIds = context.watch<PlacementsProvider>().placedEntryIds;
    final byDay = _groupByDayOfMonth(entries, _viewedMonth);

    // Sunday = column 0. DateTime.weekday: Mon=1..Sun=7 → Sun maps to 0.
    final firstOfMonth = DateTime(_viewedMonth.year, _viewedMonth.month, 1);
    final startCol = firstOfMonth.weekday % 7;
    final daysInMonth =
        DateTime(_viewedMonth.year, _viewedMonth.month + 1, 0).day;
    final isCurrentMonth =
        now.year == _viewedMonth.year && now.month == _viewedMonth.month;
    final today = isCurrentMonth ? now.day : -1;

    final selectedEntry = _selectedDay == null ? null : byDay[_selectedDay!];

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [Palette.cream, Palette.paperEdge],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              _Header(
                month: _viewedMonth,
                onPrev: () => _stepMonth(-1),
                onNext: () => _stepMonth(1),
              ),
              const SizedBox(height: 6),
              Center(child: _TodayChip(onTap: _jumpToToday)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  '${byDay.length} ${byDay.length == 1 ? "entry" : "entries"}'
                  ' this month',
                  style: AppText.patrickHand(size: 13, color: Palette.ink2),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),
              const _DayLabels(),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _CalendarGrid(
                  startCol: startCol,
                  daysInMonth: daysInMonth,
                  today: today,
                  byDay: byDay,
                  placedEntryIds: placedEntryIds,
                  selected: _selectedDay,
                  onSelect: _selectDay,
                ),
              ),
              const SizedBox(height: 18),
              if (selectedEntry != null)
                _SelectedDayCard(entry: selectedEntry)
              else if (_selectedDay != null)
                _EmptyDayCard(month: _viewedMonth, day: _selectedDay!),
              const Spacer(),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            children: [
              BottomTabBar(active: AppTab.journal, onTap: widget.onTabChange),
              const HomeIndicator(),
            ],
          ),
        ),
      ],
    );
  }

  /// Latest entry per day-of-month in the viewed month.
  Map<int, Entry> _groupByDayOfMonth(List<Entry> entries, DateTime month) {
    final out = <int, Entry>{};
    for (final e in entries) {
      final local = e.createdAt.toLocal();
      if (local.year != month.year || local.month != month.month) continue;
      // entries is newest-first; keep the first one we see for each day.
      out.putIfAbsent(local.day, () => e);
    }
    return out;
  }
}

class _Header extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _Header({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Row(
        children: [
          const GearPill(size: 32),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _NavCircle(label: '‹', onTap: onPrev),
                const SizedBox(width: 10),
                Text(
                  DateFormat('MMMM yyyy').format(month),
                  style: AppText.caveat(
                    size: 26,
                    weight: FontWeight.w700,
                    color: Palette.ink,
                  ),
                ),
                const SizedBox(width: 10),
                _NavCircle(label: '›', onTap: onNext),
              ],
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _TodayChip extends StatelessWidget {
  final VoidCallback onTap;
  const _TodayChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.leafChip, Palette.leafHi],
          ),
          border: Border.all(color: Palette.mossDk, width: 1.2),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Today',
          style: AppText.caveat(
            size: 16,
            weight: FontWeight.w700,
            color: Palette.mossDk,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _NavCircle extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _NavCircle({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.paperHi.withValues(alpha: 0.6),
          border: Border.all(color: Palette.inkSoft, width: 1.5),
        ),
        child: Text(
          label,
          style: AppText.caveat(
            size: 20,
            weight: FontWeight.w700,
            color: Palette.mossDk,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _DayLabels extends StatelessWidget {
  const _DayLabels();

  @override
  Widget build(BuildContext context) {
    const labels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: labels
            .map(
              (l) => Expanded(
                child: Center(
                  child: Text(
                    l,
                    style: AppText.patrickHand(
                      size: 12,
                      color: Palette.inkSoft,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  final int startCol;
  final int daysInMonth;
  final int today;
  final Map<int, Entry> byDay;
  final Set<String> placedEntryIds;
  final int? selected;
  final ValueChanged<int> onSelect;

  const _CalendarGrid({
    required this.startCol,
    required this.daysInMonth,
    required this.today,
    required this.byDay,
    required this.placedEntryIds,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 42,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemBuilder: (_, i) {
        final day = i - startCol + 1;
        final inMonth = day >= 1 && day <= daysInMonth;
        final entry = byDay[day];
        final future = today > 0 && day > today;
        final isToday = day == today;
        final isPlanted = entry != null && placedEntryIds.contains(entry.id);
        return _CalendarCell(
          day: day,
          inMonth: inMonth,
          entry: entry,
          future: future,
          isToday: isToday,
          isSelected: inMonth && day == selected,
          isPlanted: isPlanted,
          onTap: inMonth ? () => onSelect(day) : null,
        );
      },
    );
  }
}

class _CalendarCell extends StatelessWidget {
  final int day;
  final bool inMonth;
  final Entry? entry;
  final bool future;
  final bool isToday;
  final bool isSelected;
  final bool isPlanted;
  final VoidCallback? onTap;

  const _CalendarCell({
    required this.day,
    required this.inMonth,
    required this.entry,
    required this.future,
    required this.isToday,
    required this.isSelected,
    required this.isPlanted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPlant = entry != null;

    Color? bgTop;
    Color? bgBottom;
    if (inMonth) {
      if (hasPlant) {
        bgTop = Palette.leafChip;
        bgBottom = Palette.leafHi;
      } else if (!future) {
        bgTop = Palette.paperHi;
        bgBottom = Palette.paperLo;
      }
    }

    final border = !inMonth
        ? null
        : isSelected
            ? Border.all(color: Palette.mossDk, width: 2)
            : isToday
                ? Border.all(color: Palette.mossDk, width: 2)
                : hasPlant
                    ? Border.all(color: Palette.moss, width: 1.5)
                    : future
                        ? null
                        : Border.all(color: Palette.inkBone, width: 1.5);

    final cell = Opacity(
      opacity: inMonth ? 1 : 0.15,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: bgTop != null
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bgTop, bgBottom!],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
          border: border,
          boxShadow: hasPlant
              ? const [BoxShadow(color: Palette.moss, offset: Offset(0, 1))]
              : isToday
                  ? [
                      BoxShadow(
                        color: Palette.moss.withValues(alpha: 0.25),
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                    ]
                  : null,
        ),
        child: Stack(
          children: [
            if (future && inMonth && !isToday)
              Positioned.fill(
                child: CustomPaint(painter: _DashedBorderPainter()),
              ),
            if (inMonth)
              Positioned(
                top: 4,
                left: 6,
                child: Text(
                  '$day',
                  style: AppText.caveat(
                    size: 13,
                    weight: FontWeight.w700,
                    color: hasPlant
                        ? Palette.mossDk
                        : future
                            ? Palette.inkSoft
                            : Palette.ink2,
                    height: 1,
                  ),
                ),
              ),
            if (hasPlant)
              Center(
                child: MiniPlant(
                  kind: tierToPlantKind(entry!.qualityTier),
                  tone: _toneForTier(entry!.qualityTier),
                  size: 32,
                ),
              ),
            if (isPlanted)
              const Positioned(
                right: 3,
                bottom: 3,
                child: _PlantedDot(),
              ),
            if (isToday && !hasPlant)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'today',
                    style: AppText.caveat(
                      size: 11,
                      weight: FontWeight.w700,
                      color: Palette.mossDk,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return GestureDetector(onTap: onTap, child: cell);
  }
}

Color _toneForTier(QualityTier t) => switch (t) {
      QualityTier.sprout => Palette.leafLt,
      QualityTier.common => Palette.petalYellow,
      QualityTier.notable => Palette.petalPink,
      QualityTier.rare => Palette.petalBlush,
    };

/// Small green dot rendered at the bottom-right of calendar cells whose
/// entry has been planted in the garden.
class _PlantedDot extends StatelessWidget {
  const _PlantedDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.mossSoft, Palette.mossDk],
        ),
        border: Border.all(color: Palette.paperHi, width: 1),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Palette.inkSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12));
    final path = Path()..addRRect(rect);
    _drawDashed(canvas, path, paint, dashWidth: 4, dashSpace: 3);
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint,
      {required double dashWidth, required double dashSpace}) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => false;
}

class _SelectedDayCard extends StatelessWidget {
  final Entry entry;
  const _SelectedDayCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final created = entry.createdAt.toLocal();
    final dateLabel = DateFormat('EEEE, MMM d').format(created);
    final timeLabel = DateFormat.jm().format(created);
    final tone = _toneForTier(entry.qualityTier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.paperHi, Palette.paperLo],
          ),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
            BoxShadow(
              color: Palette.scrimLight,
              offset: const Offset(0, 6),
              blurRadius: 16,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Palette.leafChip, Palette.leafHi],
                    ),
                    border: Border.all(color: Palette.moss, width: 1.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: MiniPlant(
                      kind: tierToPlantKind(entry.qualityTier),
                      tone: tone,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: AppText.caveat(
                          size: 22,
                          weight: FontWeight.w700,
                          color: Palette.ink,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timeLabel,
                        style: AppText.patrickHand(
                          size: 12,
                          color: Palette.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Palette.lantern,
                    border: Border.all(color: Palette.seedMid, width: 1.5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+${entry.seedsAwarded}',
                    style: AppText.caveat(
                      size: 14,
                      weight: FontWeight.w700,
                      color: Palette.seedInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '"${entry.text}"',
              style: AppText.nunito(
                size: 13,
                weight: FontWeight.w600,
                color: Palette.ink,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  final DateTime month;
  final int day;
  const _EmptyDayCard({required this.month, required this.day});

  @override
  Widget build(BuildContext context) {
    final date = DateTime(month.year, month.month, day);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Palette.paperHi,
          border: Border.all(color: Palette.inkBone, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, MMM d').format(date),
                    style: AppText.caveat(
                      size: 20,
                      weight: FontWeight.w700,
                      color: Palette.ink2,
                    ),
                  ),
                  Text(
                    'no entry yet',
                    style: AppText.patrickHand(
                      size: 12,
                      color: Palette.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
