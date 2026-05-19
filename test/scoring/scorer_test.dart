import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/scorer.dart';
import 'package:thrive/core/scoring/tier.dart';

void main() {
  test('short repetitive text → sprout', () {
    // With 3+ identical priors novelty collapses; short + generic → sprout.
    final priors = List.filled(3, 'thank you');
    final r = scoreEntry('thank you', priors);
    expect(r.tier, QualityTier.sprout);
    expect(r.seedsAwarded, 5);
  });

  test('first-ever short entry gets novelty bonus → common', () {
    // <3 priors → novelty defaults to 1.0 → small bump above sprout.
    final r = scoreEntry('thank you', const []);
    expect(r.tier, QualityTier.common);
  });

  test('long, specific, novel text → notable or rare', () {
    final r = scoreEntry(
      'Maya laughed at her own joke this morning over warm coffee — '
      'the kitchen smelled like cinnamon and the rain had just stopped. '
      'Three cups in, no one wanted to leave the table.',
      const [],
    );
    expect(r.tier == QualityTier.notable || r.tier == QualityTier.rare,
        isTrue);
    expect(r.seedsAwarded, greaterThanOrEqualTo(45));
  });
}
