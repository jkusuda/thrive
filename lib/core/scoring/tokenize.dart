/// Stopwords removed from bag-of-words vectors before novelty cosine.
/// Small starter set; expand only if real entries motivate it.
const Set<String> kStopwords = {
  'a', 'an', 'and', 'are', 'as', 'at', 'be', 'but', 'by', 'for', 'from',
  'had', 'has', 'have', 'he', 'her', 'his', 'i', 'if', 'in', 'is', 'it',
  'its', 'me', 'my', 'of', 'on', 'or', 'our', 'she', 'so', 'that', 'the',
  'their', 'them', 'they', 'this', 'to', 'was', 'we', 'were', 'will',
  'with', 'you', 'your', 'am', 'm', 's', 't', 're', 've', 'll', 'd',
};

final wordSplit = RegExp(r"[^a-zA-Z']+");

/// Lowercase, split on non-letters, drop stopwords + empties.
List<String> tokenize(String text) {
  return text
      .toLowerCase()
      .split(wordSplit)
      .where((w) => w.isNotEmpty && !kStopwords.contains(w))
      .toList();
}

Map<String, int> bagOfWords(Iterable<String> tokens) {
  final bag = <String, int>{};
  for (final t in tokens) {
    bag[t] = (bag[t] ?? 0) + 1;
  }
  return bag;
}
