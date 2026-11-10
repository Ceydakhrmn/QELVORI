import 'package:flutter/widgets.dart';

import 'ai_result_sheet.dart';

/// Applies an AI result to the note's text.
///
/// With a selection, Replace swaps the selected text and Insert puts the result right after it.
/// Without one, Replace swaps the whole note and Insert adds the result at the end.
/// The cursor ends up after the new text.
TextEditingValue applyAiResult(TextEditingValue value, TextSelection? selection, AiDecision decision) {
  final text = value.text;
  final content = decision.content.trim();
  final hasRange = selection != null && selection.isValid && !selection.isCollapsed && selection.end <= text.length;

  if (decision.apply == AiApply.replace) {
    if (!hasRange) {
      return TextEditingValue(
        text: content,
        selection: TextSelection.collapsed(offset: content.length),
      );
    }
    final updated = text.replaceRange(selection.start, selection.end, content);
    return TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: selection.start + content.length),
    );
  }

  final at = hasRange ? selection.end : text.length;
  final before = text.substring(0, at);
  final after = text.substring(at);
  final separator = before.trim().isEmpty
      ? ''
      : (before.endsWith('\n\n') ? '' : (before.endsWith('\n') ? '\n' : '\n\n'));
  final trailing = after.isEmpty || after.startsWith('\n') ? '' : '\n\n';
  final inserted = '$separator$content$trailing';
  return TextEditingValue(
    text: '$before$inserted$after',
    selection: TextSelection.collapsed(offset: at + separator.length + content.length),
  );
}
