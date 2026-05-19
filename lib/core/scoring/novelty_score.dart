import 'dart:math' as math;

import 'tokenize.dart';

/// How different [text] is from the most-similar of [priorTexts].
/// Returns 1 - max(cosine). If fewer than 3 prior entries exist, returns 1.0
/// (a brand-new journal shouldn't penalize early entries).
double scoreNovelty(String text, List<String> priorTexts) {
  if (priorTexts.length < 3) return 1.0;
  final current = bagOfWords(tokenize(text));
  if (current.isEmpty) return 1.0;

  var maxSim = 0.0;
  for (final prior in priorTexts) {
    final sim = _cosine(current, bagOfWords(tokenize(prior)));
    if (sim > maxSim) maxSim = sim;
  }
  return (1.0 - maxSim).clamp(0.0, 1.0);
}

double _cosine(Map<String, int> a, Map<String, int> b) {
  if (a.isEmpty || b.isEmpty) return 0.0;
  var dot = 0;
  for (final entry in a.entries) {
    final bv = b[entry.key];
    if (bv != null) dot += entry.value * bv;
  }
  if (dot == 0) return 0.0;
  final magA = math.sqrt(a.values.fold<int>(0, (s, v) => s + v * v));
  final magB = math.sqrt(b.values.fold<int>(0, (s, v) => s + v * v));
  return dot / (magA * magB);
}
