import 'package:flutter/material.dart';

import '../theme/palette.dart';
import 'plant.dart';

/// Small plant tile used in the journal calendar grid.
class MiniPlant extends StatelessWidget {
  final PlantKind kind;
  final Color tone;
  final double size;

  const MiniPlant({
    super.key,
    required this.kind,
    this.tone = Palette.seedMid,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Plant(kind: kind, tone: tone, size: size, scale: 1.0);
  }
}
