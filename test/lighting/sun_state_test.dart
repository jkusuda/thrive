import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/lighting/sun_state.dart';

void main() {
  group('sunStateForFraction', () {
    test('noon is neutral and overhead', () {
      final s = sunStateForFraction(0.5);
      expect(s.sunHeight, closeTo(1.0, 1e-9));
      expect(s.isNight, isFalse);
      // Light tint is exactly white at noon (keyframe).
      expect(s.lightTint.r, closeTo(1.0, 1e-9));
      expect(s.lightTint.g, closeTo(1.0, 1e-9));
      expect(s.lightTint.b, closeTo(1.0, 1e-9));
      // Sun is high in the sky.
      expect(s.sunScreenY, lessThan(0.15));
      // Sun is roughly centered horizontally.
      expect(s.sunScreenX, closeTo(0.5, 1e-9));
    });

    test('midnight is the cool, dim keyframe and below horizon', () {
      final s = sunStateForFraction(0.0);
      expect(s.sunHeight, closeTo(-1.0, 1e-9));
      expect(s.isNight, isTrue);
      // Light tint should be cooler (blue > red) and dimmer than noon.
      expect(s.lightTint.b, greaterThan(s.lightTint.r));
      expect(s.lightTint.r + s.lightTint.g + s.lightTint.b,
          lessThan(3.0)); // not neutral white
      // Moon visible, sun not.
      expect(s.moonColor.a, greaterThan(0.0));
      expect(s.sunColor.a, closeTo(0.0, 1e-9));
    });

    test('dawn keyframe is warm (red > blue)', () {
      final s = sunStateForFraction(0.25);
      expect(s.lightTint.r, greaterThan(s.lightTint.b));
    });

    test('dusk keyframe is warm (red > blue)', () {
      final s = sunStateForFraction(0.75);
      expect(s.lightTint.r, greaterThan(s.lightTint.b));
    });

    test('sun screen X is monotonic across daylight', () {
      double prev = -1;
      for (var f = 0.25; f <= 0.75; f += 0.05) {
        final s = sunStateForFraction(f);
        expect(s.sunScreenX, greaterThanOrEqualTo(prev),
            reason: 'sun should move L→R as day progresses (f=$f)');
        prev = s.sunScreenX;
      }
    });

    test('sun arcs over the sky (lowest screenY near noon)', () {
      final dawn = sunStateForFraction(0.25);
      final noon = sunStateForFraction(0.5);
      final dusk = sunStateForFraction(0.75);
      expect(noon.sunScreenY, lessThan(dawn.sunScreenY));
      expect(noon.sunScreenY, lessThan(dusk.sunScreenY));
    });

    test('fractions wrap across the midnight seam', () {
      final a = sunStateForFraction(-0.05);
      final b = sunStateForFraction(0.95);
      expect(a.sunHeight, closeTo(b.sunHeight, 1e-9));
    });
  });

  group('sunStateFor(DateTime)', () {
    test('matches fraction form', () {
      final t = DateTime(2026, 5, 20, 12, 0, 0);
      final a = sunStateFor(t);
      final b = sunStateForFraction(0.5);
      expect(a.sunHeight, closeTo(b.sunHeight, 1e-9));
      expect(a.sunScreenX, closeTo(b.sunScreenX, 1e-9));
    });
  });
}
