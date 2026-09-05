import 'package:flutter/material.dart';

class Palette {
  Palette._();

  // ── Paper: warm off-white surfaces & gradients ──────────────────────────
  // Default surface/background for scaffolds, sheets and cards.
  static const cream = Color(0xFFFAF5EB);
  // Lightest paper — top of card/panel gradients.
  static const paperHi = Color(0xFFFFFCF4);
  // Darker paper — bottom of paper gradients and flat fills.
  static const paperLo = Color(0xFFF4ECD8);
  // Darkest paper — gradient edges and inactive chip fills.
  static const paperEdge = Color(0xFFE7D9B8);

  // ── Ink: text & outlines ────────────────────────────────────────────────
  // Primary text and dark fills.
  static const ink = Color(0xFF2E2A20);
  // Secondary / muted text.
  static const ink2 = Color(0xFF6A6354);
  // The chunky outline color for borders and painted strokes.
  static const inkLine = Color(0xFF4A4233);
  // Soft borders and drop shadows.
  static const inkSoft = Color(0xFFA39A85);
  // Inactive / disabled track fill (toggles, step dots, unselected chips).
  static const inkBone = Color(0xFFC8BFAD);

  // Translucent ink overlays / scrims behind modals and sheets.
  static final scrimLight = ink.withValues(alpha: 0.12);
  static final scrimMedium = ink.withValues(alpha: 0.25);
  static final scrimHeavy = ink.withValues(alpha: 0.42);

  // ── Greens: foliage & common/uncommon tiers ─────────────────────────────
  // Active accent green (toggles, loading spinner, accent borders).
  static const moss = Color(0xFF7BAE6E);
  // Dark green text and outlines on garden UI.
  static const mossDk = Color(0xFF3F6E3A);
  // Light leaf green; the common-tier marker color.
  static const leafLt = Color(0xFFA8D194);
  // Leaf highlight — top of green gradients.
  static const leafHi = Color(0xFFC8E0B4);
  // Palest leaf; ground-tile placement highlight and chip fills.
  static const leafChip = Color(0xFFDCEACC);
  // Mid green; the uncommon-tier marker color.
  static const mossMid = Color(0xFF6FA262);
  // Soft green gradient stop.
  static const mossSoft = Color(0xFF8FBA80);

  // ── Soil: garden ground & 2D iso scenes ─────────────────────────────────
  // Soil base fill in the iso scenes.
  static const soil = Color(0xFF8A6B4C);
  // Dark soil — bottom of soil gradients.
  static const soilDk = Color(0xFF6B4F36);
  // Deepest soil; shadows and dark earthy accents.
  static const soilLo = Color(0xFF5E4A33);

  // ── Clay / terracotta: pots, warm accents & danger states ───────────────
  // Terracotta pot body fill.
  static const clay = Color(0xFFD9A574);
  // Dark terracotta; danger/destructive text and outlines.
  static const clayDk = Color(0xFF8B5E37);
  // Light terracotta gradient stop.
  static const clayLt = Color(0xFFE0AC78);
  // Soft orange accents in iso art.
  static const claySoft = Color(0xFFE8A988);
  // Blush accent dots in iso art.
  static const clayBlush = Color(0xFFE5B7A4);

  // ── Sun & sky: sky scene and iso backdrops ──────────────────────────────
  // Sun disc center / glow.
  static const sun = Color(0xFFFFE89D);
  // Sun disc body (deeper yellow).
  static const sunDeep = Color(0xFFFFCA66);
  // Top of the sky gradient.
  static const skyTop = Color(0xFFC6E4DD);
  // Mid sky gradient stop.
  static const skyMid = Color(0xFFE8DDB8);
  // Hazy sky gradient stop.
  static const skyMist = Color(0xFFDAEFE6);
  // Warm lantern glow fill.
  static const lantern = Color(0xFFFCE9B0);

  // ── Petals: flower accents & rare/exotic tiers ──────────────────────────
  // Pink petals; the rare-tier marker color.
  static const petalPink = Color(0xFFE5A7B4);
  // Yellow petals / pollen; the exotic-tier marker color.
  static const petalYellow = Color(0xFFE8C967);

  // ── Seed: seed-pouch & earthy gradient accents ──────────────────────────
  // Mid seed-brown gradient stop.
  static const seedMid = Color(0xFFC99263);
  // Dark seed-brown text / accent.
  static const seedInk = Color(0xFF5E4A33);

  // Placeholder color used by TierMarker for decorations (until real voxel
  // assets land in Phase 2). Muted lavender so it reads as obviously
  // placeholder-y without clashing with the rest of the cozy palette.
  static const deco = Color(0xFFB68AE0);
}
