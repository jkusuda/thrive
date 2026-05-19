import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/novelty_score.dart';

void main() {
  test('empty prior → 1.0', () {
    expect(scoreNovelty('grateful for the rain', []), 1.0);
  });

  test('fewer than 3 prior → 1.0', () {
    expect(scoreNovelty('same', ['same']), 1.0);
    expect(scoreNovelty('same', ['same', 'same']), 1.0);
  });

  test('3 identical priors → near 0', () {
    final priors = List.filled(3, 'grateful for my family today');
    expect(scoreNovelty('grateful for my family today', priors), lessThan(0.05));
  });

  test('disjoint vocab → near 1', () {
    final priors = ['alpha beta gamma', 'delta epsilon', 'zeta eta'];
    final score = scoreNovelty('mango pineapple guava', priors);
    expect(score, greaterThan(0.95));
  });
}
