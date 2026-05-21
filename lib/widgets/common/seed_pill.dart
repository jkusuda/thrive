import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../../theme/palette.dart';

/// Pill chip showing the user's current seed balance.
/// Reads the total from [ProfileProvider]; pass [amount] to override
/// (e.g. on signed-out screens).
class SeedPill extends StatelessWidget {
  final int? amount;
  final bool small;

  const SeedPill({super.key, this.amount, this.small = false});

  @override
  Widget build(BuildContext context) {
    final h = small ? 30.0 : 36.0;
    final fs = small ? 13.0 : 15.0;
    final glyph = small ? 20.0 : 24.0;
    final value = amount ?? context.watch<ProfileProvider>().seedBalance;

    return Container(
      height: h,
      padding: const EdgeInsets.only(left: 5, right: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.paperHi, Palette.paperLo],
        ),
        border: Border.all(color: Palette.ink2, width: 1.5),
        boxShadow: [
          const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
          BoxShadow(
            color: const Color(0xFF2E2A20).withValues(alpha: 0.12),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SeedGlyph(size: glyph),
          const SizedBox(width: 8),
          Text(
            '$value',
            style: GoogleFonts.nunito(
              fontSize: fs,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class SeedGlyph extends StatelessWidget {
  final double size;
  const SeedGlyph({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Palette.seedHi, Palette.seedMid, Palette.seedDk],
          stops: [0, 0.7, 1],
        ),
        border: Border.all(color: Palette.seedDk, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        '✦',
        style: GoogleFonts.nunito(
          fontSize: size * 0.55,
          fontWeight: FontWeight.w800,
          color: Palette.seedInk,
        ),
      ),
    );
  }
}
