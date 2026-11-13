import 'package:flutter/services.dart';

/// Wraps the selection in [marker] (e.g. `**` for bold). With nothing selected, inserts
/// [placeholder] between the markers and selects it so the user can type over it.
TextEditingValue wrapSelection(TextEditingValue value, String marker, {String placeholder = 'text'}) {
  final selection = _validSelection(value);
  final text = value.text;
  final inner = selection.isCollapsed ? placeholder : selection.textInside(text);
  final replaced = text.replaceRange(selection.start, selection.end, '$marker$inner$marker');
  final innerStart = selection.start + marker.length;
  return TextEditingValue(
    text: replaced,
    selection: TextSelection(baseOffset: innerStart, extentOffset: innerStart + inner.length),
  );
}

/// Puts [prefix] (e.g. `# ` or `- `) at the start of every selected line, or removes it when
/// all of them already start with it.
TextEditingValue toggleLinePrefix(TextEditingValue value, String prefix) {
  final selection = _validSelection(value);
  final text = value.text;
  final start = text.lastIndexOf('\n', selection.start == 0 ? 0 : selection.start - 1) + 1;
  final endBreak = text.indexOf('\n', selection.end);
  final end = endBreak == -1 ? text.length : endBreak;
  final lines = text.substring(start, end).split('\n');
  final remove = lines.every((line) => line.startsWith(prefix));
  final changed = [for (final line in lines) remove ? line.substring(prefix.length) : '$prefix$line'].join('\n');
  final shift = changed.length - (end - start);
  return TextEditingValue(
    text: text.replaceRange(start, end, changed),
    selection: TextSelection.collapsed(offset: (selection.end + shift).clamp(start, start + changed.length)),
  );
}

/// Inline code for a selection within one line, a fenced block for several lines.
TextEditingValue toggleCode(TextEditingValue value) {
  final selection = _validSelection(value);
  final selected = selection.textInside(value.text);
  if (!selected.contains('\n')) {
    return wrapSelection(value, '`', placeholder: 'code');
  }
  final block = '```\n$selected\n```';
  return TextEditingValue(
    text: value.text.replaceRange(selection.start, selection.end, block),
    selection: TextSelection.collapsed(offset: selection.start + block.length),
  );
}

/// A field that was never focused has no selection; treat that as the end of the text.
TextSelection _validSelection(TextEditingValue value) =>
    value.selection.isValid ? value.selection : TextSelection.collapsed(offset: value.text.length);
