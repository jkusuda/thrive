/// Scores entry length as a proxy for effort. Thresholds based on testing:
/// <30 chars is typically too brief to be meaningful, while 150+ shows
/// genuine reflection. Buckets are lower-inclusive / upper-exclusive.
///
///   <30    → 0.0  (one-liners, too brief)
///   30–79  → 0.25 (short but valid)
///   80–149 → 0.6  (good detail)
///   ≥150   → 1.0  (thorough)
double scoreLength(int charLength) {
  if (charLength < 30) return 0.0;
  if (charLength < 80) return 0.25;
  if (charLength < 150) return 0.6;
  return 1.0;
}
