import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/decorations/decoration_species.dart';
import '../providers/decorations_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/chunky_button.dart';
import '../widgets/common/plant_preview.dart';
import '../widgets/common/pro_banner.dart';
import '../widgets/common/seed_pill.dart';
import '../widgets/common/tab_bar.dart';
import 'pro_screen.dart';
import 'seeds_screen.dart';

enum _ShopSection { decorations, bundles }

/// A "Today's pick" tile — the decoration plus its discounted price.
class _FeaturedItem {
  final DecorationSpecies decoration;
  final int discountedPrice;
  const _FeaturedItem({required this.decoration, required this.discountedPrice});

  int get originalPrice => decoration.priceSeeds;
}

/// Today's pick: a daily-seeded random selection of decorations, discounted
/// 30%. Same picks for everyone on the same calendar day; refreshes daily.
List<_FeaturedItem> _todaysPicks(DateTime now) {
  final seed = now.year * 10000 + now.month * 100 + now.day;
  final rng = math.Random(seed);
  final pool = [...kDecorationSpecies.values]..shuffle(rng);
  return pool.take(3).map((d) {
    final discounted = (d.priceSeeds * 0.7).round();
    return _FeaturedItem(decoration: d, discountedPrice: discounted);
  }).toList();
}

/// Seed bundles — names, amounts and prices are intentionally identical to
/// the ones in the seeds-sheet `_PackRow`s so both surfaces sell the same
/// SKUs at the same prices. Best-value flag is on the middle pack.
class _Bundle {
  final String name;
  final String amount;
  final String price;
  final bool best;
  const _Bundle({
    required this.name,
    required this.amount,
    required this.price,
    this.best = false,
  });
}

const _bundles = <_Bundle>[
  _Bundle(name: 'Seed pouch', amount: '300', price: r'$0.99'),
  _Bundle(name: 'Seed basket', amount: '1,800', price: r'$4.99', best: true),
  _Bundle(name: 'Seed crate', amount: '6,500', price: r'$14.99'),
];

class ShopScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;

  /// Wired by HomeShell. When set, the seeds sheet's "Write" action invokes
  /// this — typically a shell-level intent that switches to the garden tab
  /// and pops the entry-creation sheet there.
  final VoidCallback? onOpenSeedsWriteEntry;

  const ShopScreen({
    super.key,
    required this.onTabChange,
    this.onOpenSeedsWriteEntry,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  _ShopSection _section = _ShopSection.decorations;
  int _carousel = 0;
  late final List<_FeaturedItem> _featured = _todaysPicks(DateTime.now());

  void _setSection(_ShopSection s) {
    if (s == _section) return;
    setState(() => _section = s);
  }

  void _stepCarousel(int delta) {
    final n = _featured.length;
    setState(() => _carousel = (_carousel + delta + n) % n);
  }

  void _openSeeds() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x6A2E2A20),
      useSafeArea: false,
      builder: (_) => SeedsSheet(onWriteEntry: widget.onOpenSeedsWriteEntry),
    );
  }

  /// Buy → confirm → atomic RPC deducts seeds + drops a new row in
  /// `user_decorations` (inventory state). We stay on the shop tab so the
  /// user can keep browsing. [priceSeeds] is the actual amount to charge —
  /// the shelf passes the full catalog price; the spotlight passes the
  /// discounted price.
  Future<void> _onBuyDecoration(
    DecorationSpecies decoration, {
    required int priceSeeds,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x802E2A20),
      builder: (_) => _BuyConfirmDialog(
        decoration: decoration,
        priceSeeds: priceSeeds,
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<DecorationsProvider>().buy(
            decoration,
            priceSeedsOverride: priceSeeds,
          );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Added ${decoration.displayName} to inventory'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().toLowerCase().contains('insufficient')
          ? 'Not enough seeds.'
          : 'Could not buy: $e';
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [Palette.paperHi, Palette.cream, Palette.paperEdge],
                stops: const [0, 0.6, 1],
              ),
            ),
          ),
        ),

        // Content scrolls under the pinned banner + coin pill above and the
        // fixed tab bar below.
        Positioned.fill(
          top: MediaQuery.paddingOf(context).top + 80,
          bottom: 62,
          child: SingleChildScrollView(
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(top: 14, bottom: 24),
            child: Column(
              children: [
                _Spotlight(
                  item: _featured[_carousel],
                  index: _carousel,
                  total: _featured.length,
                  onPrev: () => _stepCarousel(-1),
                  onNext: () => _stepCarousel(1),
                  onBuy: (d, p) => _onBuyDecoration(d, priceSeeds: p),
                ),
                const SizedBox(height: 20),
                _SectionTabs(active: _section, onChange: _setSection),
                const SizedBox(height: 22),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: _section == _ShopSection.decorations
                      ? _DecorationsBody(
                          key: const ValueKey('dec'),
                          onBuy: (d, p) =>
                              _onBuyDecoration(d, priceSeeds: p),
                        )
                      : const _BundlesBody(key: ValueKey('bun')),
                ),
              ],
            ),
          ),
        ),

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _Awning(extraTop: MediaQuery.paddingOf(context).top),
        ),

        Positioned(
          top: MediaQuery.paddingOf(context).top + 30,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onTap: _openSeeds,
              behavior: HitTestBehavior.opaque,
              child: const SeedPill(),
            ),
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BottomTabBar(active: AppTab.shop, onTap: widget.onTabChange),
        ),
      ],
    );
  }
}

class _Awning extends StatelessWidget {
  final double extraTop;
  const _Awning({this.extraTop = 0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: extraTop + 48,
      child: CustomPaint(painter: _AwningPainter(topOffset: extraTop)),
    );
  }
}

class _AwningPainter extends CustomPainter {
  final double topOffset;
  const _AwningPainter({this.topOffset = 0});

  @override
  void paint(Canvas canvas, Size size) {
    const stripeWidth = 18.0;
    const bandHeight = 38.0;
    final t = topOffset; // convenience alias

    // Fill stripes from y=0 all the way through the safe-area extension.
    final orange = Paint()..color = Palette.claySoft;
    final cream = Paint()..color = Palette.paperHi;
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final w = math.min(stripeWidth, size.width - x);
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, t + bandHeight - 4),
        i.isEven ? orange : cream,
      );
      x += stripeWidth;
      i++;
    }

    canvas.drawRect(
      Rect.fromLTWH(0, t + bandHeight - 2, size.width, 2),
      Paint()..color = Palette.inkLine,
    );

    final scallop = Path()..moveTo(0, t + bandHeight);
    const curveW = 12.0;
    var sx = 0.0;
    while (sx < size.width) {
      scallop.quadraticBezierTo(
        sx + curveW / 2, t + bandHeight + 12,
        sx + curveW, t + bandHeight,
      );
      sx += curveW;
    }
    scallop.lineTo(size.width, t + bandHeight);
    scallop.close();
    canvas.drawPath(scallop, Paint()..color = Palette.claySoft);
    canvas.drawPath(
      scallop,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Palette.inkLine
        ..strokeWidth = 1.5,
    );

    canvas.drawRect(
      Rect.fromLTWH(0, t + bandHeight, size.width, 4),
      Paint()
        ..color = const Color(0xFF2E2A20).withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(covariant _AwningPainter old) =>
      old.topOffset != topOffset;
}

class _Spotlight extends StatelessWidget {
  final _FeaturedItem item;
  final int index;
  final int total;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final void Function(DecorationSpecies decoration, int priceSeeds) onBuy;

  const _Spotlight({
    required this.item,
    required this.index,
    required this.total,
    required this.onPrev,
    required this.onNext,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.leafChip, Palette.skyMist, Palette.skyMid],
                stops: [0, 0.6, 1],
              ),
              border: Border.all(color: Palette.inkLine, width: 1.5),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 4)),
                BoxShadow(
                  color: const Color(0xFF2E2A20).withValues(alpha: 0.15),
                  offset: const Offset(0, 8),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _CarouselArrow(
                      direction: _ArrowDir.left,
                      onTap: onPrev,
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (c, a) =>
                            FadeTransition(opacity: a, child: c),
                        child: _SpotlightContent(
                          key: ValueKey(item.decoration.id),
                          item: item,
                          onBuy: onBuy,
                        ),
                      ),
                    ),
                    _CarouselArrow(
                      direction: _ArrowDir.right,
                      onTap: onNext,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(total, (i) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _CarouselDot(active: i == index),
                    );
                  }),
                ),
              ],
            ),
          ),
          Positioned(
            top: -12,
            left: 18,
            child: Transform.rotate(
              angle: -2 * math.pi / 180,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Palette.clayLt, Palette.seedMid],
                  ),
                  border: Border.all(color: Palette.inkLine, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    const BoxShadow(
                        color: Palette.clayDk, offset: Offset(0, 3)),
                    BoxShadow(
                      color: const Color(0xFF2E2A20).withValues(alpha: 0.18),
                      offset: const Offset(0, 5),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Text(
                  "Today's pick",
                  style: AppText.caveat(
                    size: 16,
                    weight: FontWeight.w700,
                    color: const Color(0xFF3A2D1F),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightContent extends StatelessWidget {
  final _FeaturedItem item;
  final void Function(DecorationSpecies decoration, int priceSeeds) onBuy;
  const _SpotlightContent({super.key, required this.item, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    final decoration = item.decoration;
    return Row(
      children: [
        Container(
          width: 84,
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.paperHi, Palette.paperLo],
            ),
            border: Border.all(color: Palette.inkLine, width: 1.5),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
            ],
          ),
          child: DecorationPreview(decoration: decoration, size: 64),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                decoration.displayName,
                style: AppText.caveat(
                  size: 26,
                  weight: FontWeight.w700,
                  color: Palette.ink,
                  height: 1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                decoration.tagline,
                style: AppText.patrickHand(
                  size: 13,
                  color: Palette.ink2,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 9),
              GestureDetector(
                onTap: () => onBuy(decoration, item.discountedPrice),
                child: ChunkyButton(
                  variant: ButtonVariant.clay,
                  size: ButtonSize.sm,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SeedGlyph(size: 14),
                      const SizedBox(width: 6),
                      Text(
                        '${item.originalPrice}',
                        style: const TextStyle(
                          decoration: TextDecoration.lineThrough,
                          decorationThickness: 2,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('${item.discountedPrice} · Buy'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _ArrowDir { left, right }

class _CarouselArrow extends StatelessWidget {
  final _ArrowDir direction;
  final VoidCallback onTap;

  const _CarouselArrow({
    required this.direction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.paperHi.withValues(alpha: 0.8),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
          ],
        ),
        child: Text(
          direction == _ArrowDir.left ? '‹' : '›',
          style: AppText.caveat(
            size: 22,
            weight: FontWeight.w700,
            color: Palette.mossDk,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _CarouselDot extends StatelessWidget {
  final bool active;
  const _CarouselDot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: active ? 18 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: active ? Palette.mossDk : Palette.inkSoft,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  final _ShopSection active;
  final ValueChanged<_ShopSection> onChange;

  const _SectionTabs({required this.active, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _SectionChip(
          label: 'Decorations',
          active: active == _ShopSection.decorations,
          rotateDeg: -2,
          onTap: () => onChange(_ShopSection.decorations),
        ),
        const SizedBox(width: 10),
        _SectionChip(
          label: 'Seed bundles',
          active: active == _ShopSection.bundles,
          rotateDeg: 1.5,
          onTap: () => onChange(_ShopSection.bundles),
        ),
      ],
    );
  }
}

class _SectionChip extends StatelessWidget {
  final String label;
  final bool active;
  final double rotateDeg;
  final VoidCallback onTap;

  const _SectionChip({
    required this.label,
    required this.active,
    required this.rotateDeg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Transform.rotate(
        angle: rotateDeg * math.pi / 180,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? const [Palette.clayLt, Palette.seedMid]
                  : const [Palette.paperHi, Palette.paperLo],
            ),
            border: Border.all(
              color: active ? Palette.inkLine : Palette.ink2,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: active ? Palette.clayDk : Palette.inkSoft,
                offset: const Offset(0, 3),
              ),
              if (active)
                BoxShadow(
                  color: const Color(0xFF2E2A20).withValues(alpha: 0.15),
                  offset: const Offset(0, 5),
                  blurRadius: 10,
                ),
            ],
          ),
          child: Text(
            label,
            style: AppText.caveat(
              size: 19,
              weight: FontWeight.w700,
              color: active ? const Color(0xFF3A2D1F) : Palette.ink2,
            ),
          ),
        ),
      ),
    );
  }
}

class _DecorationsBody extends StatelessWidget {
  final void Function(DecorationSpecies decoration, int priceSeeds) onBuy;
  const _DecorationsBody({super.key, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    const perRow = 3;
    final all = kDecorationSpecies.values.toList(growable: false);
    final rows = <List<DecorationSpecies>>[
      for (var i = 0; i < all.length; i += perRow)
        all.sublist(i, math.min(i + perRow, all.length)),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            _Shelf(items: rows[i], onBuy: onBuy),
          ],
        ],
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  static const _slots = 3;

  final List<DecorationSpecies> items;
  final void Function(DecorationSpecies decoration, int priceSeeds) onBuy;
  const _Shelf({required this.items, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < _slots; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: i < items.length
                    ? _CosmeticTile(decoration: items[i], onBuy: onBuy)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 10,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFA07B58), Palette.soilDk],
            ),
            border: Border.all(color: Palette.inkLine, width: 1.5),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              const BoxShadow(color: Palette.soilLo, offset: Offset(0, 4)),
              BoxShadow(
                color: const Color(0xFF2E2A20).withValues(alpha: 0.18),
                offset: const Offset(0, 6),
                blurRadius: 12,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CosmeticTile extends StatelessWidget {
  final DecorationSpecies decoration;
  final void Function(DecorationSpecies decoration, int priceSeeds) onBuy;
  const _CosmeticTile({required this.decoration, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onBuy(decoration, decoration.priceSeeds),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.paperHi, Palette.paperLo],
          ),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Palette.paperLo, Palette.paperEdge],
                  ),
                  border: Border.all(color: Palette.inkSoft, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: DecorationPreview(decoration: decoration, size: 64),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              decoration.displayName,
              style: AppText.patrickHand(size: 13, color: Palette.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SeedGlyph(size: 12),
                const SizedBox(width: 4),
                Text(
                  '${decoration.priceSeeds}',
                  style: AppText.nunito(
                    size: 12,
                    weight: FontWeight.w800,
                    color: Palette.seedInk,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BundlesBody extends StatelessWidget {
  const _BundlesBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _bundles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _BundleCard(bundle: _bundles[i])),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          ProBanner(
            margin: EdgeInsets.zero,
            onView: () => Navigator.of(context).push<void>(proScreenRoute()),
          ),
        ],
      ),
    );
  }
}

/// Vertical bundle card. Same paperHi/ink-border treatment + seed-icon
/// chip + amount/price text as the seed-sheet `_PackRow`, just stacked into
/// a column so three fit across the shop's grid. The middle card carries
/// the same lantern gradient + BEST VALUE flag as the seed sheet.
class _BundleCard extends StatelessWidget {
  final _Bundle bundle;
  const _BundleCard({required this.bundle});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      decoration: BoxDecoration(
        gradient: bundle.best
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.paperHi, Palette.lantern],
              )
            : null,
        color: bundle.best ? null : Palette.paperHi,
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(14),
        boxShadow: bundle.best
            ? const [
                BoxShadow(color: Color(0x14000000), offset: Offset(0, 2)),
                BoxShadow(
                  color: Color(0x55E8C46A),
                  offset: Offset(0, 8),
                  blurRadius: 18,
                ),
              ]
            : const [
                BoxShadow(color: Color(0x10000000), offset: Offset(0, 2)),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Palette.paperLo,
              border: Border.all(color: Palette.inkLine, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/seed_icon.png',
              width: 32,
              height: 32,
              filterQuality: FilterQuality.none,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            bundle.name,
            style: AppText.nunito(
              size: 13,
              weight: FontWeight.w700,
              color: Palette.ink,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppText.nunito(
                size: 12,
                weight: FontWeight.w600,
                color: Palette.ink2,
              ),
              children: [
                TextSpan(
                  text: bundle.amount,
                  style: AppText.nunito(
                    size: 12,
                    weight: FontWeight.w800,
                    color: Palette.ink,
                  ),
                ),
                const TextSpan(text: ' seeds'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bundle.best ? Palette.clayDk : Palette.paperLo,
              border: Border.all(
                color: bundle.best ? Palette.soilLo : Palette.inkLine,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(color: Color(0x1A000000), offset: Offset(0, 2)),
              ],
            ),
            child: Text(
              bundle.price,
              style: AppText.nunito(
                size: 13,
                weight: FontWeight.w800,
                color: bundle.best ? Palette.paperHi : Palette.ink,
              ),
            ),
          ),
        ],
      ),
    );

    if (!bundle.best) return card;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(
          top: -10,
          right: 8,
          child: Transform.rotate(
            angle: -3 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Palette.leafChip,
                border: Border.all(color: Palette.mossDk, width: 1.5),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(color: Color(0x14000000), offset: Offset(0, 2)),
                ],
              ),
              child: Text(
                'BEST',
                style: AppText.nunito(
                  size: 9,
                  weight: FontWeight.w800,
                  color: Palette.mossDk,
                ).copyWith(letterSpacing: 0.8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Are you sure?" sheet shown before charging seeds. Returns true from
/// `Navigator.pop` when the user confirms, false (or null) when they back
/// out or tap the barrier.
class _BuyConfirmDialog extends StatelessWidget {
  final DecorationSpecies decoration;
  final int priceSeeds;

  const _BuyConfirmDialog({
    required this.decoration,
    required this.priceSeeds,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.paperHi, Palette.cream],
          ),
          border: Border.all(color: Palette.inkLine, width: 1.5),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 4)),
            BoxShadow(
              color: const Color(0xFF2E2A20).withValues(alpha: 0.20),
              offset: const Offset(0, 10),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Palette.paperLo, Palette.paperEdge],
                ),
                border: Border.all(color: Palette.inkSoft, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: DecorationPreview(decoration: decoration, size: 80),
            ),
            const SizedBox(height: 14),
            Text(
              decoration.displayName,
              style: AppText.caveat(
                size: 24,
                weight: FontWeight.w700,
                color: Palette.ink,
                height: 1,
              ),
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final balance = context.select<ProfileProvider, int>(
                  (p) => p.seedBalance,
                );
                final canAfford = balance >= priceSeeds;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      canAfford ? 'Are you sure?' : 'Not enough seeds',
                      style: AppText.patrickHand(
                        size: 14,
                        color: Palette.ink2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ChunkyButton(
                            variant: ButtonVariant.paper,
                            size: ButtonSize.sm,
                            onTap: () => Navigator.of(context).pop(false),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Opacity(
                            opacity: canAfford ? 1.0 : 0.45,
                            child: ChunkyButton(
                              variant: ButtonVariant.clay,
                              size: ButtonSize.sm,
                              onTap: canAfford
                                  ? () => Navigator.of(context).pop(true)
                                  : null,
                              child: canAfford
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SeedGlyph(size: 14),
                                        const SizedBox(width: 6),
                                        Text('$priceSeeds · Confirm'),
                                      ],
                                    )
                                  : const Text('Need more seeds'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

