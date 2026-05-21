// Pure time-of-day → lighting state. No Flutter widget deps beyond `Color`.
//
// `SunState` carries everything the renderer needs to dress the screen for a
// particular moment in the day: tinted sky gradient stops, sun/moon position
// and color, a light direction, and an RGBA tint to multiply onto voxel
// `UnlitMaterial.baseColorFactor`. The cycle is built from four keyframes
// (dawn, noon, dusk, midnight); `sunStateForFraction` lerps between the two
// neighboring keyframes for any 0..1 day fraction.

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:vector_math/vector_math.dart' as vm;

class SunState {
  const SunState({
    required this.sunHeight,
    required this.azimuth,
    required this.skyTop,
    required this.skyMist,
    required this.skyMid,
    required this.skyLo,
    required this.sunColor,
    required this.sunHaloColor,
    required this.moonColor,
    required this.lightDir,
    required this.lightTint,
    required this.sunScreenX,
    required this.sunScreenY,
  });

  /// -1 at midnight, +1 at solar noon (sin curve).
  final double sunHeight;

  /// Azimuth in radians. -π/2 east → 0 south → +π/2 west.
  final double azimuth;

  final Color skyTop;
  final Color skyMist;
  final Color skyMid;
  final Color skyLo;

  /// Sun disc color. Soft warm at dawn/dusk, near-white at noon.
  final Color sunColor;

  /// Soft halo color (rgba with alpha) drawn as a glow around the sun.
  final Color sunHaloColor;

  /// Non-transparent only when the sun is below the horizon. Otherwise
  /// `Color(0x00000000)`.
  final Color moonColor;

  /// Unit vector pointing from the light source toward the ground origin.
  final vm.Vector3 lightDir;

  /// RGBA multiplier applied to every voxel `baseColorFactor`. Neutral
  /// `(1,1,1,1)` at noon; warm + slightly bright at golden hour; cool +
  /// dim at midnight.
  final Color lightTint;

  /// Normalized (0..1) screen-space position of the sun/moon. Caller
  /// converts to pixels.
  final double sunScreenX;
  final double sunScreenY;

  bool get isNight => sunHeight < 0;
}

// ── Keyframes ─────────────────────────────────────────────────────────────
//
// Four moments around the clock. Sky colors stay close to the original noon
// palette to keep the cozy feel; the lightTint is intentionally subtle so
// even midnight remains readable (per design: "still readable").

class _Key {
  const _Key({
    required this.fraction,
    required this.skyTop,
    required this.skyMist,
    required this.skyMid,
    required this.skyLo,
    required this.sun,
    required this.sunHalo,
    required this.moon,
    required this.tint,
  });

  final double fraction; // 0..1 of the day
  final Color skyTop;
  final Color skyMist;
  final Color skyMid;
  final Color skyLo;
  final Color sun;
  final Color sunHalo;
  final Color moon;
  final Color tint;
}

// Day fraction reference: 0.0 = midnight, 0.25 = sunrise/dawn,
// 0.5 = noon, 0.75 = sunset/dusk.
const _midnight = _Key(
  fraction: 0.0,
  skyTop: Color(0xFF1B2440),
  skyMist: Color(0xFF2A3354),
  skyMid: Color(0xFF35406A),
  skyLo: Color(0xFF3E4C7C),
  sun: Color(0x00000000),
  sunHalo: Color(0x00000000),
  moon: Color(0xFFE8EEFF),
  tint: Color(0xFF8E97BF), // cool blue, dim but not black
);

const _dawn = _Key(
  fraction: 0.25,
  skyTop: Color(0xFFFFD9B0),
  skyMist: Color(0xFFFFC9A2),
  skyMid: Color(0xFFFBB59B),
  skyLo: Color(0xFFE9A790),
  sun: Color(0xFFFFD89A),
  sunHalo: Color(0x55FF9F6E),
  moon: Color(0x00000000),
  tint: Color(0xFFFFD2B0), // warm amber
);

const _noon = _Key(
  fraction: 0.5,
  skyTop: Color(0xFF8EC8E8),  // clear cornflower blue
  skyMist: Color(0xFFB8DDED), // pale blue haze
  skyMid: Color(0xFFE0DBBF),  // warm horizon
  skyLo: Color(0xFFDDD0A4),   // sandy ground-haze
  sun: Color(0xFFFFE89D),
  sunHalo: Color(0x73FFCA66),
  moon: Color(0x00000000),
  tint: Color(0xFFFFFFFF), // neutral
);

const _dusk = _Key(
  fraction: 0.75,
  skyTop: Color(0xFFE9B8D2),
  skyMist: Color(0xFFF1B79E),
  skyMid: Color(0xFFE89272),
  skyLo: Color(0xFFB87060),
  sun: Color(0xFFFFB060),
  sunHalo: Color(0x66FF7044),
  moon: Color(0x00000000),
  tint: Color(0xFFFFD0B5), // warm rose
);

const List<_Key> _keys = [_midnight, _dawn, _noon, _dusk];

// ── Public API ────────────────────────────────────────────────────────────

SunState sunStateFor(DateTime localTime) {
  final f = (localTime.hour + localTime.minute / 60.0 + localTime.second / 3600.0) /
      24.0;
  return sunStateForFraction(f);
}

SunState sunStateForFraction(double dayFraction) {
  final f = (dayFraction % 1.0 + 1.0) % 1.0; // wrap into [0,1)

  // Geometry: sin/cos for sun position. sunHeight is -1..+1 across the day,
  // peaking at noon (f=0.5). azimuth sweeps east→south→west across daylight.
  final theta = f * 2 * math.pi - math.pi / 2; // -π/2 at midnight, +π/2 at noon
  final sunHeight = math.sin(theta);
  final azimuth = math.cos(theta); // east(-) → west(+); used for screen X

  // Keyframe lerp.
  final (a, b, t) = _segmentFor(f);
  final tint = _lerpColor(a.tint, b.tint, t);
  final sky = (
    top: _lerpColor(a.skyTop, b.skyTop, t),
    mist: _lerpColor(a.skyMist, b.skyMist, t),
    mid: _lerpColor(a.skyMid, b.skyMid, t),
    lo: _lerpColor(a.skyLo, b.skyLo, t),
  );
  final sun = _lerpColor(a.sun, b.sun, t);
  final sunHalo = _lerpColor(a.sunHalo, b.sunHalo, t);
  final moon = _lerpColor(a.moon, b.moon, t);

  // Screen position: sweep left → right across the top of the screen
  // mapped from sunrise (f=0.25) → sunset (f=0.75). Outside that window
  // the sun is below the horizon (off-screen), but we still produce a
  // value for the moon (mirrored at f→f+0.5).
  final daylightFrac = ((f - 0.25) / 0.5).clamp(-0.5, 1.5);
  final sunScreenX = daylightFrac.clamp(0.0, 1.0);
  // y: sun at horizon (~0.55) at sunrise/sunset, near zenith (~0.08) at noon.
  final arcT = sunScreenX;
  final sunScreenY = 0.55 - math.sin(arcT * math.pi) * 0.47;

  // Light direction: from the sun's screen position down toward the
  // ground. y component is negative (light points down).
  final h = sunHeight.clamp(-1.0, 1.0);
  final lightDir = vm.Vector3(azimuth, -math.max(h.abs(), 0.15), 0.0)
    ..normalize();

  return SunState(
    sunHeight: sunHeight,
    azimuth: azimuth * (math.pi / 2),
    skyTop: sky.top,
    skyMist: sky.mist,
    skyMid: sky.mid,
    skyLo: sky.lo,
    sunColor: sun,
    sunHaloColor: sunHalo,
    moonColor: moon,
    lightDir: lightDir,
    lightTint: tint,
    sunScreenX: sunScreenX,
    sunScreenY: sunScreenY,
  );
}

// ── Helpers ───────────────────────────────────────────────────────────────

(_Key a, _Key b, double t) _segmentFor(double f) {
  // _keys is sorted by fraction ascending. Find the bracketing pair and
  // wrap dusk→midnight across the f=0/f=1 seam.
  for (var i = 0; i < _keys.length; i++) {
    final a = _keys[i];
    final b = i + 1 < _keys.length ? _keys[i + 1] : null;
    if (b != null && f >= a.fraction && f < b.fraction) {
      final t = (f - a.fraction) / (b.fraction - a.fraction);
      return (a, b, t);
    }
  }
  // Wrap segment: dusk (0.75) → midnight-of-next-day (1.0 ≡ 0.0).
  final a = _keys.last; // dusk
  final b = _keys.first; // midnight
  final span = 1.0 - a.fraction;
  final t = ((f - a.fraction) / span).clamp(0.0, 1.0);
  return (a, b, t);
}

Color _lerpColor(Color a, Color b, double t) {
  final tt = t.clamp(0.0, 1.0);
  int ch(int x, int y) => (x + (y - x) * tt).round().clamp(0, 255);
  return Color.fromARGB(
    ch(_alpha(a), _alpha(b)),
    ch(_red(a), _red(b)),
    ch(_green(a), _green(b)),
    ch(_blue(a), _blue(b)),
  );
}

int _alpha(Color c) => (c.a * 255.0).round() & 0xff;
int _red(Color c) => (c.r * 255.0).round() & 0xff;
int _green(Color c) => (c.g * 255.0).round() & 0xff;
int _blue(Color c) => (c.b * 255.0).round() & 0xff;
