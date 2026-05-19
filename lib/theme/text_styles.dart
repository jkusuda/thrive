import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

class AppText {
  AppText._();

  static TextStyle caveat({
    double size = 22,
    FontWeight weight = FontWeight.w700,
    Color color = Palette.ink,
    double? height,
  }) =>
      GoogleFonts.caveat(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle patrickHand({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = Palette.ink2,
    double? height,
    double letterSpacing = 0,
  }) =>
      GoogleFonts.patrickHand(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle nunito({
    double size = 14,
    FontWeight weight = FontWeight.w800,
    Color color = Palette.ink,
    double? height,
  }) =>
      GoogleFonts.nunito(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
}
