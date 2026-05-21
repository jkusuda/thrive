import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/chunky_button.dart';
import '../widgets/common/seed_pill.dart';
import '../widgets/common/tab_bar.dart';
import '../widgets/common/tier_marker.dart';

enum _ShopSection { decorations, bundles }

class _Cosmetic {
  final String name;
  final String tagline;
  final int price;
  final bool owned;

  const _Cosmetic({
    required this.name,
    required this.tagline,
    required this.price,
    this.owned = false,
  });
}

/// Single source of truth for shop decorations. Add new items here to make
/// them appear on the shelves and in the rotating "Today's pick" carousel.
const _decorations = <_Cosmetic>[
  _Cosmetic(
    name: 'Pebble path',
    tagline: 'A gentle trail through\nyour garden',
    price: 30,
  ),
  _Cosmetic(
    name: 'Wooden lantern',
    tagline: 'A warm glow for your\nevening reflections',
    price: 60,
  ),
  _Cosmetic(
    name: 'Stone bench',
    tagline: 'A quiet spot to rest\nand reflect',
    price: 45,
    owned: true,
  ),
  _Cosmetic(
    name: 'Mushroom patch',
    tagline: 'A little cluster of\nforest charm',
    price: 50,
  ),
  _Cosmetic(
    name: 'Flower bed',
    tagline: 'Bright blooms for\nbusy days',
    price: 80,
  ),
  _Cosmetic(
    name: 'Tiny sprout',
    tagline: 'A first green push\nof spring',
    price: 20,
    owned: true,
  ),
  _Cosmetic(
    name: 'Sakura tree',
    tagline: 'Soft pink blooms for\nspring entries',
    price: 120,
  ),
  _Cosmetic(
    name: 'Pink bloom',
    tagline: 'A single petal to mark\nthe little things',
    price: 40,
  ),
  _Cosmetic(
    name: 'Quiet bush',
    tagline: 'Round and reliable\ngreenery',
    price: 35,
  ),
  _Cosmetic(
    name: 'Old oak',
    tagline: 'Sturdy roots for\nlong reflection',
    price: 150,
  ),
  _Cosmetic(
    name: 'Garden stones',
    tagline: 'Tidy edging for\nany corner',
    price: 25,
  ),
  _Cosmetic(
    name: 'Paper lantern',
    tagline: 'A softer light for\nlate nights',
    price: 70,
  ),
];

class _FeaturedItem {
  final String name;
  final String tagline;
  final int originalPrice;
  final int price;
  const _FeaturedItem({
    required this.name,
    required this.tagline,
    required this.originalPrice,
    required this.price,
  });
}

/// Today's pick: a daily-seeded random selection of decorations, discounted
/// 30%. Same picks for everyone on the same calendar day; refreshes daily.
List<_FeaturedItem> _todaysPicks(DateTime now) {
  final seed = now.year * 10000 + now.month * 100 + now.day;
  final rng = math.Random(seed);
  final pool = [..._decorations]..shuffle(rng);
  return pool.take(3).map((c) {
    final discounted = (c.price * 0.7).round();
    return _FeaturedItem(
      name: c.name,
      tagline: c.tagline,
      originalPrice: c.price,
      price: discounted,
    );
  }).toList();
}

class _Bundle {
  final String name;
  final int seeds;
  final String price;
  const _Bundle({required this.name, required this.seeds, required this.price});
}

const _bundles = <_Bundle>[
  _Bundle(name: 'Small bag', seeds: 100, price: r'$0.99'),
  _Bundle(name: 'Pouch', seeds: 350, price: r'$2.99'),
  _Bundle(name: 'Treasure', seeds: 1500, price: r'$9.99'),
];

class ShopScreen extends StatefulWidget {
  final ValueChanged<AppTab> onTabChange;
  const ShopScreen({super.key, required this.onTabChange});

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
                ),
                const SizedBox(height: 20),
                _SectionTabs(active: _section, onChange: _setSection),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: _section == _ShopSection.decorations
                      ? const _DecorationsBody(key: ValueKey('dec'))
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
          child: const Center(child: SeedPill(amount: 248)),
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

  const _Spotlight({
    required this.item,
    required this.index,
    required this.total,
    required this.onPrev,
    required this.onNext,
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
                          key: ValueKey(item.name),
                          item: item,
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
  const _SpotlightContent({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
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
          child: const TierMarker.decoration(size: 56),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: AppText.caveat(
                  size: 26,
                  weight: FontWeight.w700,
                  color: Palette.ink,
                  height: 1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                item.tagline,
                style: AppText.patrickHand(
                  size: 13,
                  color: Palette.ink2,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 9),
              ChunkyButton(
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
                    Text('${item.price} · Buy'),
                  ],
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
  const _DecorationsBody({super.key});

  @override
  Widget build(BuildContext context) {
    const perRow = 3;
    final rows = <List<_Cosmetic>>[
      for (var i = 0; i < _decorations.length; i += perRow)
        _decorations.sublist(i, math.min(i + perRow, _decorations.length)),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            _Shelf(items: rows[i]),
          ],
        ],
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  static const _slots = 3;

  final List<_Cosmetic> items;
  const _Shelf({required this.items});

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
                    ? _CosmeticTile(item: items[i])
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
  final _Cosmetic item;
  const _CosmeticTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: item.owned
                          ? const [Palette.leafChip, Palette.skyMist]
                          : const [Palette.paperLo, Palette.paperEdge],
                    ),
                    border: Border.all(color: Palette.inkSoft, width: 1.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: TierMarker.decoration(size: 50),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.name,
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
                    '${item.price}',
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
          if (item.owned)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Palette.mossSoft, Palette.mossMid],
                  ),
                  border: Border.all(color: Palette.mossDk),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'owned',
                  style: AppText.patrickHand(
                    size: 10,
                    color: Palette.paperHi,
                  ),
                ),
              ),
            ),
        ],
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
      child: Row(
        children: [
          for (var i = 0; i < _bundles.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: _BundleCard(bundle: _bundles[i], rank: i)),
          ],
        ],
      ),
    );
  }
}

class _BundleCard extends StatelessWidget {
  final _Bundle bundle;
  final int rank;
  const _BundleCard({required this.bundle, required this.rank});

  @override
  Widget build(BuildContext context) {
    // Bigger stacks for fancier bundles.
    final seedSize = 22.0 + rank * 6;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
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
        children: [
          SizedBox(
            height: 70,
            child: CustomPaint(
              painter: _SeedStackPainter(seedCount: 1 + rank, seedSize: seedSize),
              size: Size(seedSize * 1.8, 70),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            bundle.name,
            style: AppText.caveat(
              size: 20,
              weight: FontWeight.w700,
              color: Palette.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SeedGlyph(size: 14),
              const SizedBox(width: 4),
              Text(
                '${bundle.seeds}',
                style: AppText.nunito(
                  size: 14,
                  weight: FontWeight.w800,
                  color: Palette.seedInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ChunkyButton(
            variant: ButtonVariant.clay,
            size: ButtonSize.sm,
            child: Text(bundle.price),
          ),
        ],
      ),
    );
  }
}

class _SeedStackPainter extends CustomPainter {
  final int seedCount;
  final double seedSize;
  _SeedStackPainter({required this.seedCount, required this.seedSize});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final baseY = size.height - seedSize / 2 - 2;
    final stackOffsets = [
      Offset(0, 0),
      Offset(-8, -seedSize * 0.35),
      Offset(6, -seedSize * 0.7),
    ];
    final highlight = Paint()..color = Palette.seedHi;
    final mid = Paint()..color = Palette.seedMid;
    final dk = Paint()
      ..style = PaintingStyle.stroke
      ..color = Palette.seedDk
      ..strokeWidth = 1.5;
    for (var i = 0; i < seedCount.clamp(1, stackOffsets.length); i++) {
      final off = stackOffsets[i];
      final c = Offset(cx + off.dx, baseY + off.dy);
      // body
      canvas.drawCircle(c, seedSize / 2, mid);
      // highlight (top-left arc)
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx - seedSize * 0.12, c.dy - seedSize * 0.18),
          width: seedSize * 0.6,
          height: seedSize * 0.5,
        ),
        highlight,
      );
      canvas.drawCircle(c, seedSize / 2, dk);
    }
  }

  @override
  bool shouldRepaint(covariant _SeedStackPainter old) =>
      old.seedCount != seedCount || old.seedSize != seedSize;
}

