import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/lighting_provider.dart';
import '../../theme/palette.dart';

/// Compact row of chip buttons that pin the [LightingProvider] to a
/// specific day fraction. Used to preview lighting at dawn / noon / dusk /
/// midnight without waiting for real time. Mounted only when `kDebugMode`.
class TimeOfDayDebugBar extends StatelessWidget {
  const TimeOfDayDebugBar({super.key});

  static const _entries = <(_ChipSpec, double?)>[
    (_ChipSpec('Live', Icons.access_time), null),
    (_ChipSpec('Dawn', Icons.wb_twilight), 0.25),
    (_ChipSpec('Noon', Icons.wb_sunny), 0.5),
    (_ChipSpec('Dusk', Icons.brightness_4), 0.75),
    (_ChipSpec('Night', Icons.nightlight_round), 0.0),
  ];

  @override
  Widget build(BuildContext context) {
    final lighting = context.watch<LightingProvider>();
    final current = lighting.overrideFraction;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.paperHi.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.inkLine, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (spec, frac) in _entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _ChipButton(
                label: spec.label,
                icon: spec.icon,
                active: frac == null
                    ? current == null
                    : (current != null && (current - frac).abs() < 1e-6),
                onTap: () => lighting.setOverride(frac),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipSpec {
  const _ChipSpec(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Palette.mossDk : Palette.paperLo,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Palette.inkLine, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14, color: active ? Palette.paperHi : Palette.inkLine),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Palette.paperHi : Palette.inkLine,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
