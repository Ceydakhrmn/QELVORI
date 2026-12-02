import 'dart:math' as math;

/// How one line of a note was written: how long the writer paused before working on it, how many
/// characters they deleted from it and how many times they deleted a phrase and wrote it again.
class LineStats {
  LineStats(this.text, {this.pauseMs = 0, this.backspaces = 0, this.rewrites = 0});

  /// The line as it reads now; used to find the line again when the note is reopened.
  String text;
  int pauseMs;
  int backspaces;
  int rewrites;

  bool get isEmpty => pauseMs == 0 && backspaces == 0 && rewrites == 0;

  /// How much the writer struggled with the line, for the heat map: a second of thinking is worth a
  /// point, a rewrite ten, a deleted character half.
  double get score => pauseMs / 1000 + rewrites * 10 + backspaces * 0.5;

  Map<String, Object> toJson() => {'t': text, 'p': pauseMs, 'b': backspaces, 'r': rewrites};

  factory LineStats.fromJson(Map<String, dynamic> json) => LineStats(
    json['t'] as String? ?? '',
    pauseMs: (json['p'] as num?)?.toInt() ?? 0,
    backspaces: (json['b'] as num?)?.toInt() ?? 0,
    rewrites: (json['r'] as num?)?.toInt() ?? 0,
  );
}

/// Watches a note being written, line by line. Everything is worked out from the text before and
/// after each change, so it works with any keyboard. Lines keep their numbers when lines are added
/// or removed above them.
class WritingTracker {
  WritingTracker(String text, {List<LineStats> stored = const [], DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _text = text,
      lines = _align(text, stored);

  /// A gap between two edits counts as hesitation from this long.
  static const pauseThreshold = Duration(seconds: 5);

  /// At most this much of one gap is counted (the writer may have left the phone).
  static const maxPause = Duration(minutes: 2);

  /// Deleting at least this many characters in a row and then writing again is a rewrite.
  static const rewriteThreshold = 5;

  final DateTime Function() _now;
  String _text;

  /// One entry per line of the current text.
  final List<LineStats> lines;

  DateTime? _lastEdit;
  int _deleteRun = 0;
  int? _deleteRunLine;

  /// Whether anything was recorded since the last [markSaved].
  bool get hasChanges => _dirty;
  bool _dirty = false;

  void markSaved() => _dirty = false;

  /// The writer stopped (the app went to the background or the note was left): the time away is not
  /// hesitation.
  void pause() => _lastEdit = null;

  /// Takes the new text without counting anything, e.g. after an AI edit or an inserted block.
  void sync(String text) {
    _realign(text);
    _text = text;
    _deleteRun = 0;
    _deleteRunLine = null;
  }

  /// The writer changed the text to [text].
  void onChanged(String text) {
    if (text == _text) {
      return;
    }
    final now = _now();
    final old = _text;

    // where the change is: the characters before and after it are the same in both versions
    final maxPrefix = math.min(old.length, text.length);
    var prefix = 0;
    while (prefix < maxPrefix && old.codeUnitAt(prefix) == text.codeUnitAt(prefix)) {
      prefix++;
    }
    final maxSuffix = math.min(old.length, text.length) - prefix;
    var suffix = 0;
    while (suffix < maxSuffix && old.codeUnitAt(old.length - 1 - suffix) == text.codeUnitAt(text.length - 1 - suffix)) {
      suffix++;
    }
    final removed = old.length - prefix - suffix;
    final inserted = text.length - prefix - suffix;

    _realign(text);
    _text = text;
    // the line the cursor ends up on: after pressing Enter and typing, that is the new line
    final line = _lineAt(text, prefix + inserted);
    final stats = lines[line];

    // hesitation: a long gap before this edit belongs to the line being worked on
    final last = _lastEdit;
    if (last != null) {
      final gap = now.difference(last);
      if (gap >= pauseThreshold) {
        stats.pauseMs += math.min(gap.inMilliseconds, maxPause.inMilliseconds);
        _dirty = true;
      }
    }
    _lastEdit = now;

    if (removed > 0 && inserted == 0) {
      stats.backspaces += removed;
      _deleteRun = _deleteRunLine == line ? _deleteRun + removed : removed;
      _deleteRunLine = line;
      _dirty = true;
    } else if (inserted > 0) {
      // writing again after deleting a phrase, or typing over a selected one
      if ((_deleteRunLine == line && _deleteRun >= rewriteThreshold) || removed >= rewriteThreshold) {
        stats.rewrites++;
        _dirty = true;
      }
      _deleteRun = 0;
      _deleteRunLine = null;
    }
  }

  /// The stats worth keeping: lines with something recorded.
  List<LineStats> get recorded => [
    for (final line in lines)
      if (!line.isEmpty) line,
  ];

  /// Keeps each line's stats with the line when lines above it are added or removed.
  void _realign(String text) {
    final newTexts = text.split('\n');
    final oldTexts = [for (final line in lines) line.text];
    var head = 0;
    while (head < oldTexts.length && head < newTexts.length && oldTexts[head] == newTexts[head]) {
      head++;
    }
    var tail = 0;
    while (tail < oldTexts.length - head &&
        tail < newTexts.length - head &&
        oldTexts[oldTexts.length - 1 - tail] == newTexts[newTexts.length - 1 - tail]) {
      tail++;
    }
    final oldMiddle = lines.sublist(head, lines.length - tail);
    final newMiddle = <LineStats>[
      for (var i = 0; i < newTexts.length - head - tail; i++)
        // an edited line keeps its stats; lines that were added start empty, removed ones go
        i < oldMiddle.length ? (oldMiddle[i]..text = newTexts[head + i]) : LineStats(newTexts[head + i]),
    ];
    lines.replaceRange(head, lines.length - tail, newMiddle);
  }

  static int _lineAt(String text, int offset) {
    var line = 0;
    for (var i = 0; i < offset && i < text.length; i++) {
      if (text.codeUnitAt(i) == 0x0A) {
        line++;
      }
    }
    return line;
  }

  /// Gives the stored stats back to the lines they belong to, matched by their text (the note may
  /// have been edited elsewhere since).
  static List<LineStats> _align(String text, List<LineStats> stored) {
    final unused = [...stored];
    return [
      for (final line in text.split('\n'))
        () {
          final match = line.trim().isEmpty ? -1 : unused.indexWhere((s) => s.text == line);
          return match == -1 ? LineStats(line) : unused.removeAt(match);
        }(),
    ];
  }
}
