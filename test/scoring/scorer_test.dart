import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/scorer.dart';
import 'package:thrive/core/scoring/tier.dart';

void main() {
  test('short repetitive text → common', () {
    // With 3+ identical priors novelty collapses; short + generic → lowest tier.
    final priors = List.filled(3, 'thank you');
    final r = scoreEntry('thank you', priors);
    expect(r.tier, QualityTier.common);
    expect(r.seedsAwarded, 5);
  });

  test('first-ever short entry gets novelty bonus → uncommon', () {
    // <3 priors → novelty defaults to 1.0 → small bump above the lowest tier.
    final r = scoreEntry('thank you', const []);
    expect(r.tier, QualityTier.uncommon);
  });

  test('long, specific, novel text → rare or exotic', () {
    final r = scoreEntry(
      'Maya laughed at her own joke this morning over warm coffee — '
      'the kitchen smelled like cinnamon and the rain had just stopped. '
      'Three cups in, no one wanted to leave the table.',
      const [],
    );
    expect(r.tier == QualityTier.rare || r.tier == QualityTier.exotic,
        isTrue);
    expect(r.seedsAwarded, greaterThanOrEqualTo(45));
  });
}
