/// Combines component scores into final [0.0-1.0] value. Weights are tuned
/// to reward concrete, unique entries over generic or repetitive ones.
///
/// Weights: length 30% · specificity 40% · novelty 30%
///
/// Specificity gets the highest weight (40%) because concrete details are the
/// strongest signal of genuine reflection. Length and novelty are equal (30%)
/// to balance effort with avoiding repetition.
double combineScores({
  required double length,
  required double specificity,
  required double novelty,
}) =>
    length * 0.3 + specificity * 0.4 + novelty * 0.3;
