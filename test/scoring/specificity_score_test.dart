import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/scoring/specificity_score.dart';

void main() {
  group('proper nouns', () {
    test('counts capitalized names', () {
      expect(countProperNouns('Maya laughed'), 1);
      expect(countProperNouns('The Eiffel Tower stood'), 2);
    });

    test('excludes "I" and contractions', () {
      expect(countProperNouns('I went out'), 0);
      expect(countProperNouns("I'm fine and I'll stay"), 0);
    });

    test('deduplicates repeated names', () {
      expect(countProperNouns('Maya Maya Maya'), 1);
    });

    test('counts sentence-initial proper nouns', () {
      expect(countProperNouns('Maya'), 1);
    });
  });

  group('time references', () {
    test('keywords', () {
      expect(countTimeReferences('this morning was nice'), 1);
      expect(countTimeReferences('yesterday and today'), 2);
    });

    test('clock patterns', () {
      expect(countTimeReferences('at 3pm I met her'), 1);
      expect(countTimeReferences('woke up at 8:30'), 1);
    });
  });

  group('sensory words', () {
    test('detected from lexicon', () {
      expect(countSensoryWords('the warm bread'), 1);
      expect(countSensoryWords('quiet and bright morning'), 2);
    });
  });

  group('numeric detail', () {
    test('counts numbers and dollar amounts', () {
      expect(countNumericDetails('saved \$40 on 2 things'), 2);
      expect(countNumericDetails('no numbers here'), 0);
    });
  });

  group('combined specificity', () {
    test('zero signals → 0', () {
      expect(scoreSpecificity('it was fine'), 0.0);
    });
    test('one signal → 0.3', () {
      expect(scoreSpecificity('Maya was there'), 0.3);
    });
    test('two signals → 0.6', () {
      // Maya (proper noun) + morning (time ref). "called" not in sensory lexicon.
      expect(scoreSpecificity('Maya called this morning'), 0.6);
    });
    test('three+ signals → 1.0', () {
      expect(
        scoreSpecificity('Maya laughed at 8am over warm coffee'),
        1.0,
      );
    });
  });
}
