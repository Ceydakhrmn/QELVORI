import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/ai/presentation/ai_result_sheet.dart';
import 'package:qelvori/features/ai/presentation/ai_text_edit.dart';

const _text = 'Intro line.\n\nRedis is a fast store.\n\nOutro.';
final _redis = TextSelection(baseOffset: 13, extentOffset: 13 + 'Redis is a fast store.'.length);

void main() {
  test('replace swaps only the selected text', () {
    final result = applyAiResult(
      const TextEditingValue(text: _text),
      _redis,
      const AiDecision(AiApply.replace, '- fast\n- in memory'),
    );

    expect(result.text, 'Intro line.\n\n- fast\n- in memory\n\nOutro.');
    expect(result.selection.baseOffset, 13 + '- fast\n- in memory'.length);
  });

  test('replace without a selection swaps the whole note', () {
    final result = applyAiResult(
      const TextEditingValue(text: _text),
      null,
      const AiDecision(AiApply.replace, ' Summary. '),
    );

    expect(result.text, 'Summary.');
  });

  test('insert puts the result in its own paragraph after the selection', () {
    final result = applyAiResult(
      const TextEditingValue(text: _text),
      _redis,
      const AiDecision(AiApply.insert, 'More.'),
    );

    expect(result.text, 'Intro line.\n\nRedis is a fast store.\n\nMore.\n\nOutro.');
  });

  test('insert without a selection adds the result at the end', () {
    final result = applyAiResult(const TextEditingValue(text: 'Line'), null, const AiDecision(AiApply.insert, 'Next.'));

    expect(result.text, 'Line\n\nNext.');
    expect(result.selection.baseOffset, result.text.length);
  });

  test('insert after text ending in a new line adds one more', () {
    final result = applyAiResult(
      const TextEditingValue(text: 'Line\n'),
      null,
      const AiDecision(AiApply.insert, 'Next.'),
    );

    expect(result.text, 'Line\n\nNext.');
  });
}
