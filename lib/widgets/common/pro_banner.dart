import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/text_styles.dart';
import 'chunky_button.dart';

/// "Upgrade to Pro" card. Originated in the settings sheet and reused on
/// the shop's seed-bundles tab. The View button is a callback so each host
/// can route differently — settings pops itself first and then pushes the
/// pro screen; shop just pushes.
class ProBanner extends StatelessWidget {
  final VoidCallback onView;
  final EdgeInsetsGeometry margin;

  const ProBanner({
    super.key,
    required this.onView,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.leafChip, Palette.mossSoft],
        ),
        border: Border.all(color: Palette.mossDk, width: 1.5),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Palette.mossDk, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Palette.mossDk,
              border: Border.all(color: Palette.mossDk, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '★',
                style: AppText.caveat(size: 22, color: Palette.cream),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Upgrade to Pro', style: AppText.caveat(size: 20)),
                const SizedBox(height: 2),
                Text(
                  'More perks · widget · \$5/mo',
                  style: AppText.patrickHand(size: 13, color: Palette.ink2),
                ),
              ],
            ),
          ),
          ChunkyButton(
            variant: ButtonVariant.moss,
            size: ButtonSize.sm,
            onTap: onView,
            child: const Text('View'),
          ),
        ],
      ),
    );
  }
}
