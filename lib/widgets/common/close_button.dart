import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Small circular close button used across sheets and overlays.
class CircleCloseButton extends StatelessWidget {
  final VoidCallback onTap;
  const CircleCloseButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.paperHi,
          border: Border.all(color: Palette.inkLine, width: 1.2),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.close,
          size: 18,
          color: Palette.mossDk,
        ),
      ),
    );
  }
}
