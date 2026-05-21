import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/lighting/sun_state.dart';
import '../../providers/lighting_provider.dart';

/// Sky gradient background for the garden / entry / onboarding screens.
/// Colors track the current [SunState] from [LightingProvider], so the
/// background responds to time of day.
class SkyScene extends StatelessWidget {
  const SkyScene({super.key});

  @override
  Widget build(BuildContext context) {
    final sun = context.watch<LightingProvider>().state;
    return Positioned.fill(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.35, 0.75, 1],
            colors: [
              sun.skyTop,
              sun.skyMist,
              sun.skyMid,
              sun.skyLo,
            ],
          ),
        ),
      ),
    );
  }
}

