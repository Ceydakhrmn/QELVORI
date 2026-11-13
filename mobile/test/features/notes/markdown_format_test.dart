import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/notes/presentation/markdown_format.dart';

TextEditingValue _value(String text, int start, [int? end]) => TextEditingValue(
  text: text,
  selection: TextSelection(baseOffset: start, extentOffset: end ?? start),
);

void main() {
  test('bold wraps the selection', () {
    final result = wrapSelection(_value('make this bold', 5, 9), '**');
    expect(result.text, 'make **this** bold');
    expect(result.selection.textInside(result.text), 'this');
  });

  test('bold with nothing selected inserts a placeholder to type over', () {
    final result = wrapSelection(_value('Hi ', 3), '**');
    expect(result.text, 'Hi **text**');
    expect(result.selection.textInside(result.text), 'text');
  });

  test('a heading is added to the current line and removed again', () {
    final once = toggleLinePrefix(_value('first\nsecond line', 9), '# ');
    expect(once.text, 'first\n# second line');
    expect(toggleLinePrefix(once, '# ').text, 'first\nsecond line');
  });

  test('a list marker goes on every selected line', () {
    expect(toggleLinePrefix(_value('a\nb\nc', 0, 3), '- ').text, '- a\n- b\nc');
  });

  test('code is inline for one line and a block for several', () {
    expect(toggleCode(_value('run npm test now', 4, 12)).text, 'run `npm test` now');
    expect(toggleCode(_value('a\nb', 0, 3)).text, '```\na\nb\n```');
  });

  test('works on a field that was never focused', () {
    final result = wrapSelection(const TextEditingValue(text: 'note'), '*');
    expect(result.text, 'note*text*');
  });
}
