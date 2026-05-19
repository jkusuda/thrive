import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/combine.dart';

void main() {
  test('weights: length 0.3, specificity 0.4, novelty 0.3', () {
    expect(combineScores(length: 1, specificity: 0, novelty: 0), 0.3);
    expect(combineScores(length: 0, specificity: 1, novelty: 0), 0.4);
    expect(combineScores(length: 0, specificity: 0, novelty: 1), 0.3);
    expect(combineScores(length: 1, specificity: 1, novelty: 1), 1.0);
    expect(combineScores(length: 0, specificity: 0, novelty: 0), 0.0);
  });
}
