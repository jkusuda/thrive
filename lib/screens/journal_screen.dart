import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/plants/plant_species.dart';
import '../models/entry.dart';
import '../providers/entries_provider.dart';
import '../providers/placements_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/plant_preview.dart';
import '../widgets/common/tab_bar.dart';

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
    final isFutureMonth = _viewedMonth.year > now.year ||
        (_viewedMonth.year == now.year && _viewedMonth.month > now.month);
    // today == -1  → past month (all days selectable)
    // today == 0   → future month (all in-month days blocked)
    // today == N   → current month (days > N blocked)
    final today = isCurrentMonth ? now.day : (isFutureMonth ? 0 : -1);

    final selectedEntries = _selectedDay == null ? null : byDay[_selectedDay!];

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
        // Column pins the navbar to the bottom; Expanded+SingleChildScrollView
        // fills the remaining space so there's never a floating content area.
        Positioned.fill(
          child: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 16),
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
                            selected: _selectedDay,
                            onSelect: _selectDay,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (selectedEntries != null && selectedEntries.isNotEmpty)
                          _SelectedDayList(
                            entries: selectedEntries,
                            placedEntryIds: placedEntryIds,
                          )
                        else if (_selectedDay != null)
                          _EmptyDayCard(month: _viewedMonth, day: _selectedDay!),
                      ],
                    ),
                  ),
                ),
              ),
              BottomTabBar(active: AppTab.journal, onTap: widget.onTabChange),
            ],
          ),
        ),
      ],
    );
  }

  /// All entries per day-of-month in the viewed month, newest-first.
  Map<int, List<Entry>> _groupByDayOfMonth(
      List<Entry> entries, DateTime month) {
    final out = <int, List<Entry>>{};
    for (final e in entries) {
      final local = e.createdAt.toLocal();
      if (local.year != month.year || local.month != month.month) continue;
      out.putIfAbsent(local.day, () => []).add(e);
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
  final Map<int, List<Entry>> byDay;
  final int? selected;
  final ValueChanged<int> onSelect;

  const _CalendarGrid({
    required this.startCol,
    required this.daysInMonth,
    required this.today,
    required this.byDay,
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
        final dayEntries = byDay[day];
        // today==0 means future month → all in-month days are future.
        // today>0 means current month → days after today are future.
        // today==-1 means past month → no days are future.
        final future = inMonth && (today == 0 || (today > 0 && day > today));
        final isToday = day == today;
        return _CalendarCell(
          day: day,
          inMonth: inMonth,
          hasEntry: dayEntries != null,
          future: future,
          isToday: isToday,
          isSelected: inMonth && day == selected,
          onTap: (inMonth && !future) ? () => onSelect(day) : null,
        );
      },
    );
  }
}

class _CalendarCell extends StatelessWidget {
  final int day;
  final bool inMonth;
  final bool hasEntry;
  final bool future;
  final bool isToday;
  final bool isSelected;
  final VoidCallback? onTap;

  const _CalendarCell({
    required this.day,
    required this.inMonth,
    required this.hasEntry,
    required this.future,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color? bgTop;
    Color? bgBottom;
    if (inMonth) {
      if (hasEntry) {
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
                : hasEntry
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
          boxShadow: hasEntry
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
              Center(
                child: Text(
                  '$day',
                  style: AppText.caveat(
                    size: 18,
                    weight: FontWeight.w700,
                    color: hasEntry
                        ? Palette.mossDk
                        : future
                            ? Palette.inkSoft
                            : Palette.ink2,
                    height: 1,
                  ),
                ),
              ),
            if (isToday && !hasEntry)
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: Center(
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

class _SelectedDayList extends StatelessWidget {
  final List<Entry> entries;
  final Set<String> placedEntryIds;
  const _SelectedDayList({
    required this.entries,
    required this.placedEntryIds,
  });

  @override
  Widget build(BuildContext context) {
    // Every entry in the list belongs to the same day, so the date sits
    // above as a single header. Each card carries only its time so the
    // rows read uniformly.
    final dayHeader =
        DateFormat('EEEE, MMM d').format(entries.first.createdAt.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              dayHeader,
              style: AppText.caveat(
                size: 22,
                weight: FontWeight.w700,
                color: Palette.ink,
                height: 1,
              ),
            ),
          ),
          for (int i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _SelectedDayCard(
              entry: entries[i],
              isPlanted: placedEntryIds.contains(entries[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  final Entry entry;
  final bool isPlanted;
  const _SelectedDayCard({
    required this.entry,
    required this.isPlanted,
  });

  @override
  Widget build(BuildContext context) {
    final timeLabel = DateFormat.jm().format(entry.createdAt.toLocal());

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                  child: PlantPreview(
                    species: speciesById(entry.plantSpeciesId),
                    fallbackTier: entry.qualityTier,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  timeLabel,
                  style: AppText.caveat(
                    size: 20,
                    weight: FontWeight.w700,
                    color: Palette.ink,
                    height: 1,
                  ),
                ),
              ),
              _SeedGainBadge(amount: entry.seedsAwarded),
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
          if (isPlanted) ...[
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.bottomRight,
              child: _PlantedBadge(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeedGainBadge extends StatelessWidget {
  final int amount;
  const _SeedGainBadge({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Text(
      '+$amount seeds',
      style: AppText.patrickHand(
        size: 12,
        weight: FontWeight.w700,
        color: Palette.mossDk,
      ),
    );
  }
}

class _PlantedBadge extends StatelessWidget {
  const _PlantedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Palette.leafChip,
        border: Border.all(color: Palette.moss, width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'planted',
        style: AppText.patrickHand(
          size: 11,
          weight: FontWeight.w700,
          color: Palette.mossDk,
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
                    'no entries yet',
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
