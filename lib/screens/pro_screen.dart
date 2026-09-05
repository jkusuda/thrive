import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/close_button.dart';

/// Route that pushes [ProScreen] with a slide-up + fade transition (320ms)
/// so the page rises in from the bottom of the screen instead of the
/// platform-default side push.
Route<void> proScreenRoute() {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    opaque: true,
    fullscreenDialog: true,
    pageBuilder: (_, __, ___) => const ProScreen(),
    transitionsBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Verdant full-screen Thrive PRO page. Visual only — buttons are not yet
/// wired to the purchase flow.
class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

enum _Plan { monthly, annual }

class _ProScreenState extends State<ProScreen> {
  _Plan _plan = _Plan.annual;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF182F10),
      body: Stack(
        children: [
          const Positioned.fill(child: _VerdantBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(onClose: () => Navigator.of(context).pop()),
                  const SizedBox(height: 16),
                  Image.asset(
                    'assets/example_garden.png',
                    height: 240,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'See your garden\nin full bloom.',
                    textAlign: TextAlign.center,
                    style: AppText.caveat(
                      size: 38,
                      color: Palette.cream,
                      height: 1.02,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _PerksList(),
                  const Spacer(),
                  _PricingRow(
                    selected: _plan,
                    onSelect: (p) => setState(() => _plan = p),
                  ),
                  const SizedBox(height: 12),
                  _Cta(plan: _plan),
                  const SizedBox(height: 10),
                  const _LegalRow(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Background ──────────────────────────────────────────────────────────────

class _VerdantBackground extends StatelessWidget {
  const _VerdantBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: const [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3A5E26), Color(0xFF234217), Color(0xFF182F10)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.7, -0.8),
                  radius: 0.9,
                  colors: [Color(0x4D8FC24D), Color(0x008FC24D)],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.8, 0.7),
                  radius: 0.8,
                  colors: [Color(0x29E8C46A), Color(0x00E8C46A)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Top bar ─────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final VoidCallback onClose;
  const _TopBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          'assets/seed_icon.png',
          width: 26,
          height: 26,
          filterQuality: FilterQuality.none,
        ),
        const SizedBox(width: 8),
        Text(
          'THRIVE',
          style: AppText.nunito(
            size: 13,
            weight: FontWeight.w800,
            color: Palette.cream,
          ).copyWith(letterSpacing: 2.3),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 8, 4),
          decoration: BoxDecoration(
            color: Palette.cream,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'PRO',
            style: AppText.nunito(
              size: 11,
              weight: FontWeight.w800,
              color: Palette.mossDk,
            ).copyWith(letterSpacing: 2.4),
          ),
        ),
        const Spacer(),
        CircleCloseButton(onTap: onClose),
      ],
    );
  }
}

// ── Perks list ──────────────────────────────────────────────────────────────

enum _PerkIcon { coin, flower, fence, widgetTile }

class _Perk {
  final _PerkIcon icon;
  final String title;
  final String desc;
  const _Perk(this.icon, this.title, this.desc);
}

const _perks = <_Perk>[
  _Perk(
    _PerkIcon.fence,
    'More decorations',
    'Stones, fences, lanterns and seasonal sets.',
  ),
  _Perk(
    _PerkIcon.flower,
    'Plant customization',
    'Pick the bloom that fits your day after writing.',
  ),
  _Perk(
    _PerkIcon.coin,
    'More daily rewards',
    'Bigger login bonus and a higher daily seed cap.',
  ),
  _Perk(
    _PerkIcon.widgetTile,
    'iOS home-screen widget',
    'A glance of green from your home screen.',
  ),
];

class _PerksList extends StatelessWidget {
  const _PerksList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _perks.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _PerkRow(perk: _perks[i]),
        ],
      ],
    );
  }
}

class _PerkRow extends StatelessWidget {
  final _Perk perk;
  const _PerkRow({required this.perk});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          height: 28,
          child: CustomPaint(painter: _PerkIconPainter(perk.icon)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                perk.title,
                style: AppText.nunito(
                  size: 14,
                  weight: FontWeight.w700,
                  color: Palette.cream,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                perk.desc,
                style: AppText.nunito(
                  size: 12,
                  weight: FontWeight.w400,
                  color: Palette.cream.withValues(alpha: 0.68),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Pricing ─────────────────────────────────────────────────────────────────

class _PricingRow extends StatelessWidget {
  final _Plan selected;
  final ValueChanged<_Plan> onSelect;
  const _PricingRow({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _PricingPill(
            label: 'MONTHLY',
            amount: r'$5',
            per: '/mo',
            subAmount: 'billed monthly',
            selected: selected == _Plan.monthly,
            onTap: () => onSelect(_Plan.monthly),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PricingPill(
            label: 'ANNUAL',
            amount: r'$40',
            per: '/yr',
            subAmount: r'about $3.33 / mo',
            selected: selected == _Plan.annual,
            saveBadge: 'SAVE 33%',
            onTap: () => onSelect(_Plan.annual),
          ),
        ),
      ],
    );
  }
}

class _PricingPill extends StatelessWidget {
  final String label;
  final String amount;
  final String per;
  final String subAmount;
  final bool selected;
  final String? saveBadge;
  final VoidCallback onTap;

  const _PricingPill({
    required this.label,
    required this.amount,
    required this.per,
    required this.subAmount,
    required this.selected,
    required this.onTap,
    this.saveBadge,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? Palette.cream
        : Palette.cream.withValues(alpha: 0.06);
    final border = selected
        ? Palette.cream
        : Palette.cream.withValues(alpha: 0.45);
    final fg = selected ? Palette.mossDk : Palette.cream;
    final fgFaint =
        selected ? Palette.mossDk.withValues(alpha: 0.7) : Palette.cream.withValues(alpha: 0.7);

    final pill = GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x73000000),
                    offset: Offset(0, 8),
                    blurRadius: 20,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppText.nunito(
                size: 10.5,
                weight: FontWeight.w700,
                color: fgFaint,
              ).copyWith(letterSpacing: 1.8),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: AppText.caveat(
                    size: 32,
                    color: fg,
                    height: 1.0,
                  ).copyWith(letterSpacing: -0.4),
                ),
                const SizedBox(width: 2),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    per,
                    style: AppText.nunito(
                      size: 13,
                      weight: FontWeight.w500,
                      color: fgFaint,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              subAmount,
              style: AppText.nunito(
                size: 11,
                weight: FontWeight.w500,
                color: fgFaint,
              ),
            ),
          ],
        ),
      ),
    );

    if (saveBadge == null) return pill;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        pill,
        Positioned(
          top: -10,
          right: -6,
          child: Transform.rotate(
            angle: 3 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 3, 8, 4),
              decoration: BoxDecoration(
                color: const Color(0xFFC4533F),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99C4533F),
                    offset: Offset(0, 4),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Text(
                saveBadge!,
                style: AppText.nunito(
                  size: 10,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ).copyWith(letterSpacing: 0.8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── CTA ─────────────────────────────────────────────────────────────────────

class _Cta extends StatelessWidget {
  final _Plan plan;
  const _Cta({required this.plan});

  @override
  Widget build(BuildContext context) {
    final sub = plan == _Plan.annual
        ? 'then \$40/year · cancel anytime'
        : 'then \$5/month · cancel anytime';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
        decoration: BoxDecoration(
          color: Palette.cream,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x598FC24D),
              offset: Offset(0, 10),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'Start 7-day free trial',
              style: AppText.nunito(
                size: 16,
                weight: FontWeight.w800,
                color: Palette.mossDk,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: AppText.nunito(
                size: 11.5,
                weight: FontWeight.w500,
                color: Palette.mossDk.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Legal row ───────────────────────────────────────────────────────────────

class _LegalRow extends StatelessWidget {
  const _LegalRow();

  @override
  Widget build(BuildContext context) {
    final style = AppText.nunito(
      size: 10.5,
      weight: FontWeight.w500,
      color: Palette.cream.withValues(alpha: 0.45),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Restore', style: style),
        Text('  ·  ', style: style),
        Text('Terms', style: style),
        Text('  ·  ', style: style),
        Text('Privacy', style: style),
      ],
    );
  }
}

// ── Perk icon painter ──────────────────────────────────────────────────────
// Pixel-art icons ported from the design's drawIconCoin/Flower/Fence/Widget
// SVGs. Each draws on a 24×24 grid scaled to whatever size the row gives us.

class _PerkIconPainter extends CustomPainter {
  final _PerkIcon icon;
  const _PerkIconPainter(this.icon);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    void px(double x, double y, double w, double h, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(x * s, y * s, w * s, h * s),
        Paint()..color = color,
      );
    }

    void stroke(double x, double y, double w, double h, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(x * s, y * s, w * s, h * s),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }

    switch (icon) {
      case _PerkIcon.coin:
        const seedLt = Color(0xFFF4D68A);
        const seedMd = Color(0xFFE8C46A);
        const seedDk = Color(0xFF1B3812);
        px(6, 3, 12, 2, seedLt);
        px(4, 5, 16, 14, seedLt);
        px(6, 19, 12, 2, seedLt);
        stroke(6, 3, 12, 2, seedDk);
        stroke(4, 5, 16, 14, seedDk);
        stroke(6, 19, 12, 2, seedDk);
        px(9, 9, 6, 6, seedMd);
        px(8, 11, 2, 2, Colors.white.withValues(alpha: 0.4));
        break;
      case _PerkIcon.flower:
        const stemDk = Color(0xFF3F6B25);
        const petal = Color(0xFFE4A3C0);
        const petalDk = Color(0xFFC46A8F);
        const pollen = Color(0xFFF4D68A);
        px(10, 14, 2, 8, stemDk);
        px(8, 4, 2, 2, petal);
        px(12, 4, 2, 2, petal);
        px(6, 6, 2, 2, petal);
        px(14, 6, 2, 2, petal);
        px(8, 8, 6, 2, petal);
        px(6, 10, 2, 2, petal);
        px(14, 10, 2, 2, petal);
        px(8, 12, 6, 2, petalDk);
        px(10, 6, 2, 6, pollen);
        break;
      case _PerkIcon.fence:
        const wood = Color(0xFFC89A64);
        const woodDk = Color(0xFF5D3A1C);
        px(3, 6, 4, 14, wood);
        px(9.5, 4, 4, 16, wood);
        px(16, 6, 4, 14, wood);
        px(2, 10, 20, 2, wood);
        px(2, 15, 20, 2, wood);
        stroke(3, 6, 4, 14, woodDk);
        stroke(9.5, 4, 4, 16, woodDk);
        stroke(16, 6, 4, 14, woodDk);
        stroke(2, 10, 20, 2, woodDk);
        stroke(2, 15, 20, 2, woodDk);
        px(4, 4, 2, 2, woodDk);
        px(10.5, 2, 2, 2, woodDk);
        px(17, 4, 2, 2, woodDk);
        break;
      case _PerkIcon.widgetTile:
        const card = Colors.white;
        const cardLine = Color(0xFF1B3812);
        const grass = Color(0xFF6E9447);
        const stem = Color(0xFF3F6B25);
        const petal = Color(0xFFE4A3C0);
        const pollen = Color(0xFFF4D68A);
        final cardRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(2 * s, 2 * s, 20 * s, 20 * s),
          Radius.circular(4 * s),
        );
        canvas.drawRRect(cardRect, Paint()..color = card);
        canvas.drawRRect(
          cardRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = cardLine,
        );
        px(5, 14, 14, 3, grass);
        px(9, 9, 2, 6, stem);
        px(8, 7, 4, 2, petal);
        px(13, 11, 2, 4, stem);
        px(12, 9, 4, 2, pollen);
        canvas.drawCircle(Offset(17 * s, 6 * s), 1.2 * s, Paint()..color = pollen);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PerkIconPainter old) => old.icon != icon;
}
