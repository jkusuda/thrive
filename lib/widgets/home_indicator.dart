import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// iOS-style home indicator bar shown at the bottom of screens.
class HomeIndicator extends StatelessWidget {
  const HomeIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.only(bottom: 5),
      color: const Color(0xF0FFFCF4),
      child: Container(
        width: 134,
        height: 4,
        decoration: BoxDecoration(
          color: Palette.scrimMedium,
          borderRadius: BorderRadius.circular(100),
        ),
      ),
    );
  }
}
