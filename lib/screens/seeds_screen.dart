import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/profile_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/daily_checkin_button.dart';

/// "Earn & gather" seeds sheet — balance hero, a couple of ways to earn, then
/// the App Store packs. Shown as a modal bottom sheet over the garden.
class SeedsSheet extends StatelessWidget {
  final int? balance;

  /// Invoked when the user taps "Write" on the Write an entry card. The sheet
  /// pops itself first, then calls this — typically the host switches to the
  /// journal tab.
  final VoidCallback? onWriteEntry;

  const SeedsSheet({super.key, this.balance, this.onWriteEntry});

  @override
  Widget build(BuildContext context) {
    final value = balance ?? context.watch<ProfileProvider>().seedBalance;

    return Container(
      decoration: const BoxDecoration(
        color: Palette.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Palette.inkLine, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Color(0x30000000),
            offset: Offset(0, -6),
            blurRadius: 22,
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Palette.inkSoft,
                borderRadius: BorderRadius.circular(5),
              ),
            ),

            const SizedBox(height: 14),
            _BalanceHero(value: value),

            const Padding(
              padding: EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: _SectionHeader(title: 'Earn seeds', aux: 'FREE · DAILY'),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: _DailyCheckInRow(),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: _WriteEntryRow(
                onWrite: () {
                  Navigator.of(context).pop();
                  onWriteEntry?.call();
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: _SectionHeader(title: 'Or buy a pouch', aux: 'APP STORE'),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: _PackRow(name: 'Seed pouch', amount: '300', price: r'$0.99'),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: _PackRow(
                name: 'Seed basket',
                amount: '1,800',
                price: r'$4.99',
                best: true,
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: _PackRow(
                name: 'Seed crate',
                amount: '6,500',
                price: r'$14.99',
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: _FooterFine(),
            ),
            SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }
}

// ── Balance hero ────────────────────────────────────────────────────────────

class _BalanceHero extends StatelessWidget {
  final int value;
  const _BalanceHero({required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Transform.translate(
              offset: const Offset(0, -2),
              child: Image.asset(
                'assets/seed_icon.png',
                width: 56,
                height: 56,
                filterQuality: FilterQuality.none,
              ),
            ),
            const SizedBox(width: 2),
            TweenAnimationBuilder<double>(
              // TweenAnimationBuilder re-runs from its previous `end` to the
              // new `end` whenever `end` changes — so claiming a check-in
              // (which bumps the balance through ProfileProvider) drives the
              // count up smoothly.
              tween: Tween<double>(end: value.toDouble()),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                v.round().toString(),
                style: AppText.caveat(size: 64, color: Palette.ink, height: 1.0)
                    .copyWith(letterSpacing: -1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'seeds',
          style: AppText.nunito(
            size: 12,
            weight: FontWeight.w600,
            color: Palette.ink2,
          ).copyWith(letterSpacing: 0.5),
        ),
      ],
    );
  }
}

// ── Section header ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String aux;
  const _SectionHeader({required this.title, required this.aux});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppText.caveat(size: 22, color: Palette.ink, height: 1.0),
        ),
        Text(
          aux,
          style: AppText.patrickHand(
            size: 10,
            color: Palette.inkSoft,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }
}

// ── Earn rows ───────────────────────────────────────────────────────────────

class _EarnCard extends StatelessWidget {
  final Widget child;
  const _EarnCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x10000000), offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}

class _DailyCheckInRow extends StatelessWidget {
  const _DailyCheckInRow();

  @override
  Widget build(BuildContext context) {
    final streak = context.watch<ProfileProvider>().checkinStreak;
    return _EarnCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Palette.paperLo,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Palette.inkLine, width: 1.5),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CustomPaint(painter: _PixelStarPainter()),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily check-in',
                  style: AppText.nunito(
                    size: 15,
                    weight: FontWeight.w700,
                    color: Palette.ink,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                _StreakLine(streak: streak),
              ],
            ),
          ),
          const DailyCheckinButton(),
        ],
      ),
    );
  }
}

class _StreakLine extends StatelessWidget {
  final int streak;
  const _StreakLine({required this.streak});

  @override
  Widget build(BuildContext context) {
    if (streak <= 0) {
      return Text(
        'Start your streak',
        style: AppText.nunito(
          size: 12,
          weight: FontWeight.w500,
          color: Palette.ink2,
        ),
      );
    }
    return Text(
      '$streak-day streak',
      style: AppText.nunito(
        size: 12,
        weight: FontWeight.w800,
        color: Palette.mossDk,
      ),
    );
  }
}

class _WriteEntryRow extends StatelessWidget {
  final VoidCallback onWrite;
  const _WriteEntryRow({required this.onWrite});

  @override
  Widget build(BuildContext context) {
    return _EarnCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Palette.paperLo,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Palette.inkLine, width: 1.5),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CustomPaint(painter: _NotebookPainter()),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Write an entry',
                  style: AppText.nunito(
                    size: 15,
                    weight: FontWeight.w700,
                    color: Palette.ink,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Richer entries earn more seeds',
                  style: AppText.nunito(
                    size: 12,
                    weight: FontWeight.w500,
                    color: Palette.ink2,
                  ),
                ),
              ],
            ),
          ),
          _WriteButton(onTap: onWrite),
        ],
      ),
    );
  }
}

class _WriteButton extends StatelessWidget {
  final VoidCallback onTap;
  const _WriteButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Palette.moss,
          border: Border.all(color: Palette.mossDk, width: 1.5),
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(color: Color(0x2E000000), offset: Offset(0, 2)),
          ],
        ),
        child: Text(
          'WRITE',
          style: AppText.nunito(
            size: 12,
            weight: FontWeight.w800,
            color: Palette.paperHi,
          ).copyWith(letterSpacing: 0.6),
        ),
      ),
    );
  }
}

// ── Pack row ────────────────────────────────────────────────────────────────

class _PackRow extends StatelessWidget {
  final String name;
  final String amount;
  final String price;
  final bool best;

  const _PackRow({
    required this.name,
    required this.amount,
    required this.price,
    this.best = false,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: best
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.paperHi, Palette.lantern],
              )
            : null,
        color: best ? null : Palette.paperHi,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: best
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
      child: Row(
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.nunito(
                    size: 15,
                    weight: FontWeight.w700,
                    color: Palette.ink,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 3),
                RichText(
                  text: TextSpan(
                    style: AppText.nunito(
                      size: 12,
                      weight: FontWeight.w600,
                      color: Palette.ink2,
                    ),
                    children: [
                      TextSpan(
                        text: amount,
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
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: best ? Palette.clayDk : Palette.paperLo,
              border: Border.all(
                color: best ? Palette.soilLo : Palette.inkLine,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(color: Color(0x1A000000), offset: Offset(0, 2)),
              ],
            ),
            child: Text(
              price,
              style: AppText.nunito(
                size: 14,
                weight: FontWeight.w800,
                color: best ? Palette.paperHi : Palette.ink,
              ),
            ),
          ),
        ],
      ),
    );

    if (!best) return card;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(
          top: -10,
          right: 14,
          child: Transform.rotate(
            angle: -3 * 3.14159265 / 180,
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
                'BEST VALUE',
                style: AppText.nunito(
                  size: 10,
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

// ── Footer ──────────────────────────────────────────────────────────────────

class _FooterFine extends StatelessWidget {
  const _FooterFine();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Palette.inkSoft, width: 1, style: BorderStyle.solid),
        ),
      ),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: AppText.patrickHand(size: 12, color: Palette.inkSoft),
          children: [
            TextSpan(
              text: 'Seeds never expire',
              style: AppText.patrickHand(
                size: 12,
                weight: FontWeight.w700,
                color: Palette.ink2,
              ),
            ),
            const TextSpan(text: ' · purchases handled by Apple'),
          ],
        ),
      ),
    );
  }
}

// ── Pixel-star painter for the daily check-in card ─────────────────────────

class _PixelStarPainter extends CustomPainter {
  const _PixelStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 22.0; // design grid is 22 units
    final outline = Paint()..color = Palette.clayDk;
    final body = Paint()..color = Palette.sunDeep;
    final center = Paint()..color = Palette.sun;

    void px(double x, double y, double w, double h, Paint p) {
      canvas.drawRect(Rect.fromLTWH(x * s, y * s, w * s, h * s), p);
    }

    // Outline tips
    void tip(double x, double y, double w, double h) {
      px(x, y, w, h, outline);
      px(x + 0.4, y + 0.4, w - 0.8, h - 0.8, body);
    }

    tip(9, 2, 4, 4); // top
    tip(9, 16, 4, 4); // bottom
    tip(2, 9, 4, 4); // left
    tip(16, 9, 4, 4); // right
    tip(6, 6, 3, 3); // tl corner
    tip(13, 6, 3, 3); // tr corner
    tip(6, 13, 3, 3); // bl corner
    tip(13, 13, 3, 3); // br corner

    // bright center
    px(8, 8, 6, 6, center);
  }

  @override
  bool shouldRepaint(covariant _PixelStarPainter old) => false;
}

// Pixel notebook for the "Write an entry" card. 22×22 grid scaled to fit.
class _NotebookPainter extends CustomPainter {
  const _NotebookPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 22.0;
    final outline = Paint()..color = Palette.inkLine;
    final cover = Paint()..color = Palette.mossDk;
    final page = Paint()..color = Palette.paperHi;
    final rule = Paint()..color = Palette.inkSoft;
    final binder = Paint()..color = Palette.clayDk;

    void px(double x, double y, double w, double h, Paint p) {
      canvas.drawRect(Rect.fromLTWH(x * s, y * s, w * s, h * s), p);
    }

    // cover (back) + outline
    px(4, 3, 15, 17, cover);
    px(4, 3, 15, 1, outline);
    px(4, 19, 15, 1, outline);
    px(18, 3, 1, 17, outline);

    // page (overlapping right side of cover)
    px(6, 4, 12, 15, page);

    // ruled lines
    px(8, 7, 8, 1, rule);
    px(8, 10, 8, 1, rule);
    px(8, 13, 8, 1, rule);
    px(8, 16, 5, 1, rule);

    // spiral binder dots on the left edge
    px(4, 5, 2, 2, binder);
    px(4, 9, 2, 2, binder);
    px(4, 13, 2, 2, binder);
    px(4, 17, 2, 2, binder);
  }

  @override
  bool shouldRepaint(covariant _NotebookPainter old) => false;
}
