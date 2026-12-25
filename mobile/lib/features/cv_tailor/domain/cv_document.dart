/// The tailored CV read as plain blocks for a PDF page: the same lines in the same order, with the
/// Markdown marks taken off. Nothing is added, dropped or reordered.
library;

enum CvBlockKind {
  /// The first `#` heading: the person's name at the top of the page.
  name,

  /// A section heading such as `## Experience` (or a later `#` heading).
  heading,

  /// A smaller heading such as `### Intern · 2024`.
  subheading,

  /// A list item; [CvBlock.marker] keeps its number if it had one.
  bullet,

  /// Any other line.
  paragraph,

  /// A `---` line.
  rule,
}

/// A run of text with one style.
class CvSpan {
  const CvSpan(this.text, {this.bold = false, this.italic = false});

  final String text;
  final bool bold;
  final bool italic;

  @override
  bool operator ==(Object other) =>
      other is CvSpan && other.text == text && other.bold == bold && other.italic == italic;

  @override
  int get hashCode => Object.hash(text, bold, italic);

  @override
  String toString() => '${bold ? '**' : ''}${italic ? '_' : ''}$text';
}

class CvBlock {
  const CvBlock(this.kind, this.spans, {this.marker, this.level = 0});

  final CvBlockKind kind;
  final List<CvSpan> spans;

  /// "1." for a numbered item; null for a bullet.
  final String? marker;

  /// How deeply a list item is indented: 0 for a top-level item.
  final int level;

  String get text => spans.map((s) => s.text).join();

  @override
  String toString() => '${kind.name}: $text';
}

final _heading = RegExp(r'^(#{1,6})\s+(.*?)\s*#*\s*$');
final _bullet = RegExp(r'^(\s*)([-*+•]|\d{1,3}[.)])\s+(.*)$');
final _rule = RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$');
final _tableDivider = RegExp(r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$');

/// Reads [markdown] into blocks, one per non-empty line, in order.
List<CvBlock> parseCvMarkdown(String markdown) {
  final blocks = <CvBlock>[];
  var sawName = false;
  var inCode = false;
  for (final raw in markdown.replaceAll('\r\n', '\n').split('\n')) {
    if (raw.trimLeft().startsWith('```')) {
      inCode = !inCode;
      continue;
    }
    if (raw.trim().isEmpty) {
      continue;
    }
    if (inCode) {
      blocks.add(CvBlock(CvBlockKind.paragraph, [CvSpan(raw.trim())]));
      continue;
    }
    if (_rule.hasMatch(raw)) {
      blocks.add(const CvBlock(CvBlockKind.rule, []));
      continue;
    }
    if (_tableDivider.hasMatch(raw) && raw.contains('-')) {
      continue;
    }
    final heading = _heading.firstMatch(raw);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final spans = parseInline(heading.group(2)!);
      if (spans.isEmpty) {
        continue;
      }
      final kind = level == 1 && !sawName
          ? CvBlockKind.name
          : level <= 2
          ? CvBlockKind.heading
          : CvBlockKind.subheading;
      sawName = sawName || kind == CvBlockKind.name;
      blocks.add(CvBlock(kind, spans));
      continue;
    }
    final bullet = _bullet.firstMatch(raw);
    if (bullet != null) {
      final indent = bullet.group(1)!.replaceAll('\t', '    ').length;
      final mark = bullet.group(2)!;
      final spans = parseInline(bullet.group(3)!);
      if (spans.isNotEmpty) {
        blocks.add(
          CvBlock(
            CvBlockKind.bullet,
            spans,
            marker: RegExp(r'^\d').hasMatch(mark) ? mark.replaceAll(')', '.') : null,
            level: (indent ~/ 2).clamp(0, 3),
          ),
        );
      }
      continue;
    }
    var line = raw.trim();
    if (line.startsWith('>')) {
      line = line.replaceFirst(RegExp(r'^>+\s?'), '');
    }
    if (line.startsWith('|') || line.endsWith('|')) {
      final cells = line.split('|').map((c) => c.trim()).where((c) => c.isNotEmpty);
      line = cells.join(' · ');
    }
    final spans = parseInline(line);
    if (spans.isNotEmpty) {
      blocks.add(CvBlock(CvBlockKind.paragraph, spans));
    }
  }
  return blocks;
}

final _link = RegExp(r'!?\[([^\]]*)\]\(([^)]*)\)');
final _autoLink = RegExp(r'<((?:https?://|mailto:)[^>]+)>');

/// Splits a line into styled runs: `**bold**`, `*italic*` / `_italic_`, `` `code` `` (plain), links as
/// their text. A `[placeholder]` without a link is kept as it is.
List<CvSpan> parseInline(String line) {
  var text = line
      .replaceAllMapped(_link, (m) => m.group(1)!.isEmpty ? m.group(2)! : m.group(1)!)
      .replaceAllMapped(_autoLink, (m) => m.group(1)!.replaceFirst('mailto:', ''))
      .replaceAll(RegExp(r'<br\s*/?>'), ' ');
  // escaped marks such as \\* stay as text: hide them from the parser and put them back at the end
  text = text.replaceAllMapped(
    RegExp(r'\\([\\`*_{}\[\]()#+\-.!|])'),
    (m) => String.fromCharCode(0xE000 + m.group(1)!.codeUnitAt(0)),
  );
  final spans = <CvSpan>[];
  var bold = false;
  var italic = false;
  final buffer = StringBuffer();
  void flush() {
    if (buffer.isNotEmpty) {
      spans.add(CvSpan(_unhide(buffer.toString()), bold: bold, italic: italic));
      buffer.clear();
    }
  }

  var i = 0;
  while (i < text.length) {
    final rest = text.substring(i);
    if (rest.startsWith('**') || rest.startsWith('__')) {
      final mark = rest.substring(0, 2);
      if (bold || text.indexOf(mark, i + 2) > i + 2) {
        flush();
        bold = !bold;
        i += 2;
        continue;
      }
    }
    final c = text[i];
    if (c == '`') {
      final end = text.indexOf('`', i + 1);
      if (end > i) {
        buffer.write(text.substring(i + 1, end));
        i = end + 1;
        continue;
      }
    }
    if ((c == '*' || c == '_') && _opensOrClosesItalic(text, i, italic)) {
      flush();
      italic = !italic;
      i += 1;
      continue;
    }
    buffer.write(c);
    i += 1;
  }
  flush();
  // a mark left open is shown as plain text rather than styling the rest of the line
  final merged = <CvSpan>[];
  for (final s in spans) {
    if (merged.isNotEmpty && merged.last.bold == s.bold && merged.last.italic == s.italic) {
      merged[merged.length - 1] = CvSpan(merged.last.text + s.text, bold: s.bold, italic: s.italic);
    } else {
      merged.add(s);
    }
  }
  final trimmed = merged.where((s) => s.text.isNotEmpty).toList();
  if (trimmed.isEmpty || trimmed.every((s) => s.text.trim().isEmpty)) {
    return const [];
  }
  trimmed[0] = CvSpan(trimmed[0].text.trimLeft(), bold: trimmed[0].bold, italic: trimmed[0].italic);
  final last = trimmed.length - 1;
  trimmed[last] = CvSpan(trimmed[last].text.trimRight(), bold: trimmed[last].bold, italic: trimmed[last].italic);
  return trimmed.where((s) => s.text.isNotEmpty).toList();
}

String _unhide(String s) =>
    s.replaceAllMapped(RegExp('[\uE000-\uE07F]'), (m) => String.fromCharCode(m.group(0)!.codeUnitAt(0) - 0xE000));

/// `*` or `_` toggles italic only next to a word: "C*" or "snake_case" stay as they are.
bool _opensOrClosesItalic(String text, int i, bool italic) {
  final c = text[i];
  final before = i > 0 ? text[i - 1] : ' ';
  final after = i + 1 < text.length ? text[i + 1] : ' ';
  bool word(String ch) => RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(ch);
  if (c == '_' && word(before) && word(after)) {
    return false;
  }
  if (italic) {
    return before.trim().isNotEmpty;
  }
  return after.trim().isNotEmpty && text.indexOf(c, i + 1) > i + 1 && !(word(before) && c == '_');
}

/// The person's name for the file name and the PDF title: the first `#` heading, if any.
String? cvName(List<CvBlock> blocks) {
  for (final b in blocks) {
    if (b.kind == CvBlockKind.name) {
      return b.text;
    }
  }
  return null;
}

/// A safe file name stem: "Ceyda Kahraman" and "Backend Developer" give "Ceyda_Kahraman_CV_Backend_Developer".
String cvFileStem({String? name, String? role}) {
  String clean(String s) => s
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|#%&{}$!@+`=()\[\]]'), '')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  final parts = [
    if (name != null && clean(name).isNotEmpty) clean(name),
    'CV',
    if (role != null && clean(role).isNotEmpty) clean(role),
  ];
  final stem = parts.join('_');
  return stem.length > 80 ? stem.substring(0, 80) : stem;
}
