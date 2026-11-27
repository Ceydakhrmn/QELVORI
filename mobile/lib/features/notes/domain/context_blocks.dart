/// Smart time blocks: parts of a note that only matter at certain times. In Markdown they look like
///
/// ```
/// :::context[morning]
/// - Review the day's plan
/// :::
/// ```
///
/// Several contexts can be combined (`:::context[weekend, morning]`); the block is active only when all
/// of them are. Times are the device's local time.
enum NoteContext {
  morning(label: 'Morning', when: 'in the morning', hours: '06:00–12:00'),
  afternoon(label: 'Afternoon', when: 'in the afternoon', hours: '12:00–18:00'),
  evening(label: 'Evening', when: 'in the evening', hours: '18:00–02:00'),
  night(label: 'Night', when: 'at night', hours: '02:00–06:00'),
  weekday(label: 'Weekdays', when: 'on weekdays', hours: 'Monday–Friday'),
  weekend(label: 'Weekend', when: 'at the weekend', hours: 'Saturday–Sunday');

  const NoteContext({required this.label, required this.when, required this.hours});

  final String label;

  /// Completes "This block is active …".
  final String when;

  /// When it is active, for the block picker.
  final String hours;

  bool isActiveAt(DateTime time) {
    final hour = time.hour;
    return switch (this) {
      morning => hour >= 6 && hour < 12,
      afternoon => hour >= 12 && hour < 18,
      // runs past midnight
      evening => hour >= 18 || hour < 2,
      night => hour >= 2 && hour < 6,
      weekday => time.weekday <= DateTime.friday,
      weekend => time.weekday >= DateTime.saturday,
    };
  }

  static NoteContext? fromName(String name) {
    final key = name.trim().toLowerCase();
    for (final context in values) {
      if (context.name == key) {
        return context;
      }
    }
    return null;
  }
}

/// A piece of a note: plain Markdown, or a smart time block.
sealed class NoteSegment {
  const NoteSegment();
}

class MarkdownSegment extends NoteSegment {
  const MarkdownSegment(this.markdown);

  final String markdown;
}

class ContextBlock extends NoteSegment {
  const ContextBlock({required this.contexts, required this.markdown});

  /// All must hold at once for the block to be active.
  final List<NoteContext> contexts;
  final String markdown;

  bool isActiveAt(DateTime time) => contexts.every((c) => c.isActiveAt(time));

  /// "Weekend · Morning"
  String get label => contexts.map((c) => c.label).join(' · ');

  /// "This block is active at the weekend, in the morning"
  String get inactiveText => 'This block is active ${contexts.map((c) => c.when).join(', ')}';
}

final _opening = RegExp(r'^\s*:::\s*context\s*\[([^\]]*)\]\s*$', caseSensitive: false);
final _closing = RegExp(r'^\s*:::\s*$');
final _fence = RegExp(r'^\s*(```|~~~)');

/// The contexts named in an opening line, or null when it is not one (unknown names included).
List<NoteContext>? _contextsOf(String line) {
  final match = _opening.firstMatch(line);
  if (match == null) {
    return null;
  }
  final names = match.group(1)!.split(',').where((n) => n.trim().isNotEmpty).toList();
  final contexts = <NoteContext>[];
  for (final name in names) {
    final context = NoteContext.fromName(name);
    if (context == null) {
      return null;
    }
    if (!contexts.contains(context)) {
      contexts.add(context);
    }
  }
  return contexts.isEmpty ? null : contexts;
}

/// Whether [line] opens or closes a smart time block; such lines are left out of short previews.
bool isContextMarker(String line) => _contextsOf(line) != null || _closing.hasMatch(line);

/// Splits [markdown] into plain parts and smart time blocks. Markers inside code blocks are ignored,
/// and an opening line without its closing `:::` (or with an unknown context) stays plain text, so a
/// note is never hidden by a typo.
List<NoteSegment> parseContextBlocks(String markdown) {
  final lines = markdown.split('\n');
  final segments = <NoteSegment>[];
  final plain = <String>[];
  var inCode = false;
  var i = 0;

  void flushPlain() {
    if (plain.isNotEmpty) {
      final text = plain.join('\n');
      if (text.trim().isNotEmpty) {
        segments.add(MarkdownSegment(text));
      }
      plain.clear();
    }
  }

  while (i < lines.length) {
    final line = lines[i];
    if (_fence.hasMatch(line)) {
      inCode = !inCode;
    }
    final contexts = inCode ? null : _contextsOf(line);
    if (contexts == null) {
      plain.add(line);
      i++;
      continue;
    }
    // find the closing line, skipping code blocks inside the block
    var end = -1;
    var innerCode = false;
    for (var j = i + 1; j < lines.length; j++) {
      if (_fence.hasMatch(lines[j])) {
        innerCode = !innerCode;
      } else if (!innerCode && _closing.hasMatch(lines[j])) {
        end = j;
        break;
      }
    }
    if (end == -1) {
      plain.add(line);
      i++;
      continue;
    }
    flushPlain();
    segments.add(ContextBlock(contexts: contexts, markdown: lines.sublist(i + 1, end).join('\n').trim()));
    i = end + 1;
  }
  flushPlain();
  return segments;
}

/// Whether [markdown] has at least one smart time block.
bool hasContextBlocks(String markdown) => parseContextBlocks(markdown).any((s) => s is ContextBlock);
