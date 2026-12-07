/// Finds a job posting's keywords in a CV the way the server does (CvKeywords.java), so the match score
/// can change on the device as the user accepts or rejects edits: case does not matter, and neither do
/// dots, hyphens or accents, so "Node.js" matches "nodejs" and "Full-stack" matches "full stack".
library;

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', //
  'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ı': 'i', 'ğ': 'g', 'ñ': 'n', 'ò': 'o', 'ó': 'o', //
  'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ş': 's', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ý': 'y', //
  'ÿ': 'y', '̇': '',
};

final _separator = RegExp(r"[^\p{L}\p{N}+#.\-'’]+", unicode: true);
final _joiners = RegExp(r"[.\-'’]");

/// Lower case without accents: "İş" and "is" compare equal, so do "Résumé" and "resume".
String foldText(String text) {
  final lower = text.replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase();
  final out = StringBuffer();
  for (final char in lower.split('')) {
    out.write(_accents[char] ?? char);
  }
  return out.toString();
}

/// Words in a comparable form, without the dots, hyphens and apostrophes inside them ("Node.js" is
/// "nodejs"). "+" and "#" stay, for C++ and C#.
List<String> keywordTokens(String text) => [
  for (final part in foldText(text).split(_separator))
    if (part.replaceAll(_joiners, '') case final token when token.isNotEmpty) token,
];

/// Whether [text] contains [keyword], as whole words.
bool containsKeyword(String text, String keyword) => _contains(keywordTokens(text), keyword);

bool _contains(List<String> tokens, String keyword) {
  final wanted = keywordTokens(keyword);
  if (wanted.isEmpty) {
    return false;
  }
  final joined = wanted.join();
  for (var i = 0; i < tokens.length; i++) {
    // the keyword's words in a row
    if (i + wanted.length <= tokens.length) {
      var all = true;
      for (var j = 0; j < wanted.length; j++) {
        if (tokens[i + j] != wanted[j]) {
          all = false;
          break;
        }
      }
      if (all) {
        return true;
      }
    }
    // or written together or apart: "nodejs" and "node js"
    final together = StringBuffer();
    for (var j = i; j < tokens.length && j < i + 3; j++) {
      together.write(tokens[j]);
      if (together.toString() == joined) {
        return true;
      }
    }
  }
  return false;
}

/// Percent of [keywords] found in [text], 0 to 100.
int keywordScore(String text, List<String> keywords) {
  if (keywords.isEmpty) {
    return 0;
  }
  final tokens = keywordTokens(text);
  final found = keywords.where((k) => _contains(tokens, k)).length;
  return (100 * found / keywords.length).round();
}

/// The keywords [text] does not contain, in their order.
List<String> missingKeywords(String text, List<String> keywords) {
  final tokens = keywordTokens(text);
  return [
    for (final k in keywords)
      if (!_contains(tokens, k)) k,
  ];
}
