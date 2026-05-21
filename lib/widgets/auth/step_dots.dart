import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Three-dot progress indicator for the onboarding flow.
/// Active dot expands to 22px wide; inactive dots stay 7px.
class StepDots extends StatelessWidget {
  final int step;
  final int total;

  const StepDots({super.key, this.step = 0, this.total = 3});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final active = i == step;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: active ? Palette.mossDk : Palette.inkSoft,
            ),
          ),
        );
      }),
    );
  }
}
