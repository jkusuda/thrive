import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/length_score.dart';

void main() {
  test('length score buckets', () {
    expect(scoreLength(0), 0.0);
    expect(scoreLength(29), 0.0);
    expect(scoreLength(30), 0.25);
    expect(scoreLength(79), 0.25);
    expect(scoreLength(80), 0.6);
    expect(scoreLength(149), 0.6);
    expect(scoreLength(150), 1.0);
    expect(scoreLength(1000), 1.0);
  });
}
