import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/palette.dart';

enum ButtonVariant { moss, clay, paper }

enum ButtonSize { sm, md, lg }

class _Variant {
  final List<Color> gradient;
  final Color shadow;
  final Color text;
  final Color border;
  const _Variant(this.gradient, this.shadow, this.text, this.border);
}

const _variants = <ButtonVariant, _Variant>{
  ButtonVariant.moss: _Variant(
    [Palette.mossSoft, Palette.mossMid],
    Palette.mossDk,
    Palette.paperHi,
    Palette.mossDk,
  ),
  ButtonVariant.clay: _Variant(
    [Palette.clayLt, Palette.seedMid],
    Palette.clayDk,
    Color(0xFF3A2D1F),
    Palette.clayDk,
  ),
  ButtonVariant.paper: _Variant(
    [Palette.paperHi, Palette.paperLo],
    Palette.inkSoft,
    Palette.ink,
    Palette.ink2,
  ),
};

/// Chunky pill button — gradient fill, double box-shadow (offset chunk + soft
/// drop), optional rotation. Matches `HiButton` in `hifi-kit.jsx`.
class ChunkyButton extends StatelessWidget {
  final Widget child;
  final ButtonVariant variant;
  final ButtonSize size;
  final double rotateDeg;
  final VoidCallback? onTap;

  const ChunkyButton({
    super.key,
    required this.child,
    this.variant = ButtonVariant.moss,
    this.size = ButtonSize.md,
    this.rotateDeg = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final v = _variants[variant]!;
    final padding = switch (size) {
      ButtonSize.sm => const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      ButtonSize.md => const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ButtonSize.lg => const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
    };
    final fontSize = switch (size) {
      ButtonSize.sm => 13.0,
      ButtonSize.md => 15.0,
      ButtonSize.lg => 17.0,
    };
    return Transform.rotate(
      angle: rotateDeg * math.pi / 180,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: v.border, width: 1.5),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: v.gradient,
            ),
            boxShadow: [
              BoxShadow(color: v.shadow, offset: const Offset(0, 3)),
              BoxShadow(
                color: const Color(0xFF2E2A20).withValues(alpha: 0.15),
                offset: const Offset(0, 6),
                blurRadius: 12,
              ),
            ],
          ),
          child: DefaultTextStyle(
            style: GoogleFonts.nunito(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: v.text,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
