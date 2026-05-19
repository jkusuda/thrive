import 'tokenize.dart';

/// Concreteness proxy. Counts signals across four detectors, then buckets:
///   0 → 0.0, 1 → 0.3, 2 → 0.6, 3+ → 1.0
double scoreSpecificity(String text) {
  final signals = countProperNouns(text) +
      countTimeReferences(text) +
      countSensoryWords(text) +
      countNumericDetails(text);
  if (signals <= 0) return 0.0;
  if (signals == 1) return 0.3;
  if (signals == 2) return 0.6;
  return 1.0;
}

/// First-person tokens that should never be counted as proper nouns.
const _kFirstPerson = {'I', "I'm", "I'll", "I've", "I'd"};

final _properTokenSplit = RegExp(r'\s+');
final _properValid = RegExp(r"^[A-Z][A-Za-z']*$");

/// Capitalized tokens that aren't first-person "I"/"I'm" or common stopwords
/// (skips sentence-initial "The", "And", etc.). Counted unique, so
/// "Maya Maya" is one signal.
int countProperNouns(String text) {
  final unique = <String>{};
  for (final raw in text.split(_properTokenSplit)) {
    final t = raw.replaceAll(RegExp(r'^[^A-Za-z]+|[^A-Za-z\x27]+$'), '');
    if (t.isEmpty) continue;
    if (_kFirstPerson.contains(t)) continue;
    if (kStopwords.contains(t.toLowerCase())) continue;
    if (_properValid.hasMatch(t)) unique.add(t);
  }
  return unique.length;
}

final _kTimeRefs = RegExp(
  r"\b(morning|afternoon|evening|night|tonight|today|yesterday|tomorrow|"
  r"noon|midnight|dawn|dusk|sunrise|sunset|breakfast|lunch|dinner|"
  r"monday|tuesday|wednesday|thursday|friday|saturday|sunday|"
  r"january|february|march|april|june|july|august|september|october|"
  r"november|december|"
  r"minute|minutes|hour|hours|week|weeks|month|months|year|years)\b"
  r"|\bat\s+\d{1,2}(:\d{2})?\s*(am|pm)?\b"
  r"|\b\d{1,2}:\d{2}\s*(am|pm)?\b"
  r"|\b\d{1,2}\s*(am|pm)\b",
  caseSensitive: false,
);

int countTimeReferences(String text) =>
    _kTimeRefs.allMatches(text).length;

const Set<String> kSensoryLexicon = {
  'bright', 'dim', 'golden', 'silver', 'glow', 'shimmer', 'sparkle',
  'dark', 'shadow',
  'quiet', 'loud', 'silent', 'laughter', 'laughed', 'hum', 'crackle',
  'rustle', 'song',
  'smelled', 'smells', 'aroma', 'sweet', 'bitter', 'salty', 'fresh',
  'warm', 'steaming',
  'cold', 'hot', 'cool', 'soft', 'rough', 'smooth', 'crisp', 'damp',
  'wet',
  'breeze', 'wind', 'rain', 'sunny', 'cloudy', 'misty',
};

int countSensoryWords(String text) {
  var count = 0;
  for (final w in text.toLowerCase().split(wordSplit)) {
    if (kSensoryLexicon.contains(w)) count++;
  }
  return count;
}

final _kNumericDetail = RegExp(r'\$?\d+(\.\d+)?');

int countNumericDetails(String text) =>
    _kNumericDetail.allMatches(text).length;
