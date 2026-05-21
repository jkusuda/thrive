import 'package:flutter/material.dart';

class Palette {
  Palette._();

  static const cream = Color(0xFFFAF5EB);
  static const paperHi = Color(0xFFFFFCF4);
  static const paperLo = Color(0xFFF4ECD8);
  static const paperEdge = Color(0xFFE7D9B8);

  static const ink = Color(0xFF2E2A20);
  static const ink2 = Color(0xFF6A6354);
  static const inkLine = Color(0xFF4A4233);
  static const inkSoft = Color(0xFFA39A85);
  static const inkBone = Color(0xFFC8BFAD);

  // Common overlays
  static final scrimLight = ink.withValues(alpha: 0.12);
  static final scrimMedium = ink.withValues(alpha: 0.25);
  static final scrimHeavy = ink.withValues(alpha: 0.42);

  static const moss = Color(0xFF7BAE6E);
  static const mossDk = Color(0xFF3F6E3A);
  static const leafLt = Color(0xFFA8D194);
  static const leafHi = Color(0xFFC8E0B4);
  static const leafChip = Color(0xFFDCEACC);
  static const mossMid = Color(0xFF6FA262);
  static const mossSoft = Color(0xFF8FBA80);

  static const soil = Color(0xFF8A6B4C);
  static const soilDk = Color(0xFF6B4F36);
  static const soilLo = Color(0xFF5E4A33);
  static const soilHi = Color(0xFF9B7754);
  static const soilSide = Color(0xFFA07B58);

  static const clay = Color(0xFFD9A574);
  static const clayDk = Color(0xFF8B5E37);
  static const clayLt = Color(0xFFE0AC78);
  static const claySoft = Color(0xFFE8A988);
  static const clayBlush = Color(0xFFE5B7A4);

  static const sun = Color(0xFFFFE89D);
  static const sunDeep = Color(0xFFFFCA66);
  static const skyTop = Color(0xFFC6E4DD);
  static const skyMid = Color(0xFFE8DDB8);
  static const skyLo = Color(0xFFE0CFA0);
  static const skyMist = Color(0xFFDAEFE6);
  static const lantern = Color(0xFFFCE9B0);

  static const petalPink = Color(0xFFE5A7B4);
  static const petalBlush = Color(0xFFF2C2C7);
  static const petalPale = Color(0xFFFCE4E7);
  static const petalLight = Color(0xFFF8D6DA);
  static const petalYellow = Color(0xFFE8C967);
  static const petalRose = Color(0xFFB86676);
  static const stemRed = Color(0xFF7C3F2B);

  static const seedHi = Color(0xFFF1C58A);
  static const seedMid = Color(0xFFC99263);
  static const seedDk = Color(0xFF8B5E37);
  static const seedInk = Color(0xFF5E4A33);

  // Placeholder color used by TierMarker for decorations (until real voxel
  // assets land in Phase 2). Muted lavender so it reads as obviously
  // placeholder-y without clashing with the rest of the cozy palette.
  static const deco = Color(0xFFB68AE0);
}
