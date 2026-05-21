import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/profile_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/common/chunky_button.dart';
import '../widgets/common/seed_accent.dart';
import '../widgets/common/seed_pill.dart';

/// Balance-hero seeds sheet. Shown as a modal bottom sheet over the garden.
/// Pulls the live balance from [EntriesProvider]; pass [balance] to override.
class SeedsSheet extends StatelessWidget {
  final int? balance;

  const SeedsSheet({super.key, this.balance});

  @override
  Widget build(BuildContext context) {
    final value = balance ?? context.watch<ProfileProvider>().seedBalance;

    return Container(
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const SizedBox(width: 24),
                Expanded(
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Palette.inkSoft,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Text('×',
                      style: AppText.caveat(size: 22, color: Palette.mossDk)),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Column(
              children: [
                Text(
                  'Your seed balance',
                  style: AppText.patrickHand(size: 14, color: Palette.ink2),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          center: Alignment(-0.4, -0.4),
                          colors: [
                            Palette.seedHi,
                            Palette.seedMid,
                            Palette.seedDk
                          ],
                          stops: [0, 0.6, 1],
                        ),
                        border: Border.all(color: Palette.soilDk, width: 2),
                        boxShadow: [
                          const BoxShadow(
                            color: Palette.soilDk,
                            offset: Offset(0, 3),
                          ),
                          BoxShadow(
                            color: const Color(0xFF2E2A20)
                                .withValues(alpha: 0.15),
                            offset: const Offset(0, 6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '✦',
                          style: AppText.nunito(
                              size: 30, color: Palette.seedInk),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$value',
                      style: AppText.nunito(
                              size: 56, color: Palette.ink, height: 1.0)
                          .copyWith(letterSpacing: -1),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Container(
            margin: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Palette.paperHi,
              border: Border.all(
                  color: Palette.inkSoft.withValues(alpha: 0.55), width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const SeedAccent(size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style:
                          AppText.patrickHand(size: 13, color: Palette.ink2),
                      children: [
                        const TextSpan(
                            text:
                                'Plant a specific gratitude. Bigger plants earn '),
                        TextSpan(
                          text: 'more seeds',
                          style: AppText.patrickHand(
                            size: 13,
                            color: Palette.clayDk,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('Get more seeds', style: AppText.caveat(size: 22)),
                Text('via App Store',
                    style:
                        AppText.patrickHand(size: 12, color: Palette.inkSoft)),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
            child: Column(
              children: const [
                _BundleRow(name: 'Small pouch', amount: 50, price: r'$0.99'),
                SizedBox(height: 12),
                _BundleRow(
                  name: 'Sack',
                  amount: 200,
                  price: r'$2.99',
                  badge: 'best value',
                  isBest: true,
                ),
                SizedBox(height: 12),
                _BundleRow(name: 'Granary', amount: 750, price: r'$9.99'),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            child: Text(
              'Seeds never expire · purchases handled by Apple',
              style: AppText.patrickHand(size: 12, color: Palette.inkSoft),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _BundleRow extends StatelessWidget {
  final String name;
  final int amount;
  final String price;
  final String? badge;
  final bool isBest;

  const _BundleRow({
    required this.name,
    required this.amount,
    required this.price,
    this.badge,
    this.isBest = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
          BoxShadow(
            color: Color(0x1A2E2A20),
            offset: Offset(0, 6),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.paperLo, Palette.skyMid],
              ),
              border: Border.all(color: Palette.inkLine, width: 1.5),
            ),
            child: Center(
              child: _SeedCluster(count: (amount / 80).clamp(1, 3).round()),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.caveat(size: 20)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const SeedGlyph(size: 11),
                    const SizedBox(width: 4),
                    RichText(
                      text: TextSpan(
                        style: AppText.patrickHand(
                            size: 13, color: Palette.ink2),
                        children: [
                          TextSpan(
                            text: '$amount',
                            style:
                                AppText.nunito(size: 13, color: Palette.ink),
                          ),
                          const TextSpan(text: ' seeds'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ChunkyButton(
            variant: isBest ? ButtonVariant.clay : ButtonVariant.paper,
            size: ButtonSize.sm,
            child: Text(price),
          ),
        ],
      ),
    );

    if (badge == null) return row;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        row,
        Positioned(
          top: -10,
          right: 12,
          child: Transform.rotate(
            angle: -0.052,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Palette.leafChip,
                border: Border.all(color: Palette.mossDk, width: 1.5),
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(color: Palette.mossDk, offset: Offset(0, 2)),
                ],
              ),
              child: Text(badge!,
                  style: AppText.caveat(size: 13, color: Palette.mossDk)),
            ),
          ),
        ),
      ],
    );
  }
}

class _SeedCluster extends StatelessWidget {
  final int count;
  const _SeedCluster({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final sz = 12.0 + i * 2;
        return Transform.translate(
          offset: Offset(-3.0 * (count - 1 - i), 0),
          child: Container(
            width: sz,
            height: sz,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.clay,
              border: Border.all(color: Palette.clayDk, width: 1.2),
            ),
          ),
        );
      }),
    );
  }
}
