import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_theme.dart';
import 'package:qelvori/features/notes/domain/context_blocks.dart';
import 'package:qelvori/features/notes/presentation/context_markdown.dart';
import 'package:qelvori/features/notes/presentation/markdown_format.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

// 25 November 2026 is a Wednesday, 28 November a Saturday
DateTime wednesday(int hour, [int minute = 0]) => DateTime(2026, 11, 25, hour, minute);
DateTime saturday(int hour) => DateTime(2026, 11, 28, hour);

const note = '''# Day plan

Always here.

:::context[morning]
- Review the plan
:::

:::context[evening]
- Write the journal
:::

:::context[weekend, morning]
- Long breakfast
:::
''';

Future<void> _pumpPreview(WidgetTester tester, String data, DateTime now, {bool dark = false}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(
        body: ContextMarkdown(data: data, now: () => now),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('when a context is active', () {
    test('morning, afternoon and night follow the clock', () {
      expect(NoteContext.morning.isActiveAt(wednesday(5, 59)), isFalse);
      expect(NoteContext.morning.isActiveAt(wednesday(6)), isTrue);
      expect(NoteContext.morning.isActiveAt(wednesday(11, 59)), isTrue);
      expect(NoteContext.afternoon.isActiveAt(wednesday(12)), isTrue);
      expect(NoteContext.afternoon.isActiveAt(wednesday(18)), isFalse);
      expect(NoteContext.night.isActiveAt(wednesday(3)), isTrue);
    });

    test('the evening runs past midnight until 02:00', () {
      expect(NoteContext.evening.isActiveAt(wednesday(17, 59)), isFalse);
      expect(NoteContext.evening.isActiveAt(wednesday(18)), isTrue);
      expect(NoteContext.evening.isActiveAt(wednesday(23, 30)), isTrue);
      expect(NoteContext.evening.isActiveAt(wednesday(1, 59)), isTrue);
      expect(NoteContext.evening.isActiveAt(wednesday(2)), isFalse);
    });

    test('weekdays and the weekend follow the calendar', () {
      expect(NoteContext.weekday.isActiveAt(wednesday(10)), isTrue);
      expect(NoteContext.weekend.isActiveAt(wednesday(10)), isFalse);
      expect(NoteContext.weekend.isActiveAt(saturday(10)), isTrue);
      expect(NoteContext.weekday.isActiveAt(saturday(10)), isFalse);
    });
  });

  group('parseContextBlocks', () {
    test('splits a note into plain parts and blocks', () {
      final segments = parseContextBlocks(note);

      expect(segments.whereType<MarkdownSegment>().single.markdown, contains('Always here.'));
      final blocks = segments.whereType<ContextBlock>().toList();
      expect(blocks.map((b) => b.contexts), [
        [NoteContext.morning],
        [NoteContext.evening],
        [NoteContext.weekend, NoteContext.morning],
      ]);
      expect(blocks.first.markdown, '- Review the plan');
    });

    test('a combined block needs all of its contexts', () {
      final both = parseContextBlocks(note).whereType<ContextBlock>().last;

      expect(both.isActiveAt(saturday(9)), isTrue);
      expect(both.isActiveAt(wednesday(9)), isFalse);
      expect(both.isActiveAt(saturday(20)), isFalse);
      expect(both.label, 'Weekend · Morning');
      expect(both.inactiveText, 'This block is active at the weekend, in the morning');
    });

    test('names are read loosely: any case, spaces, repeats', () {
      final block = parseContextBlocks(':::Context[ Evening , evening ]\nx\n:::').single as ContextBlock;

      expect(block.contexts, [NoteContext.evening]);
    });

    test('a typo never hides text: unknown contexts and unclosed blocks stay plain', () {
      for (final text in [
        ':::context[lunch]\nsoup\n:::',
        ':::context[morning]\nsoup, never closed',
        ':::context[]\nsoup\n:::',
      ]) {
        final segments = parseContextBlocks(text);
        expect(segments.whereType<ContextBlock>(), isEmpty, reason: text);
        expect((segments.single as MarkdownSegment).markdown, contains('soup'), reason: text);
      }
      expect((parseContextBlocks(':::context[lunch]\nsoup\n:::').single as MarkdownSegment).markdown, contains('soup'));
    });

    test('markers inside code are text, and code inside a block does not close it', () {
      const inCode = '```\n:::context[morning]\nx\n:::\n```';
      expect(parseContextBlocks(inCode).whereType<ContextBlock>(), isEmpty);

      const codeInBlock = ':::context[morning]\n```\n:::\n```\nafter\n:::';
      final block = parseContextBlocks(codeInBlock).single as ContextBlock;
      expect(block.markdown, '```\n:::\n```\nafter');
    });
  });

  group('insertContextBlock', () {
    test('wraps the selection on lines of its own and selects the inside', () {
      final result = insertContextBlock(
        const TextEditingValue(text: 'Plan: stretch now', selection: TextSelection(baseOffset: 6, extentOffset: 17)),
        NoteContext.morning,
      );

      expect(result.text, 'Plan: \n:::context[morning]\nstretch now\n:::');
      expect(result.selection.textInside(result.text), 'stretch now');
    });

    test('with nothing selected it leaves a placeholder to type over', () {
      final result = insertContextBlock(
        const TextEditingValue(text: 'Top\nBottom', selection: TextSelection.collapsed(offset: 4)),
        NoteContext.evening,
      );

      expect(result.text, 'Top\n:::context[evening]\nShown in the evening\n:::\nBottom');
      expect(result.selection.textInside(result.text), 'Shown in the evening');
      expect(parseContextBlocks(result.text).whereType<ContextBlock>(), hasLength(1));
    });
  });

  test('note cards leave the block markers out of the preview', () {
    final card = testNote(content: ':::context[morning]\nReview the plan\n:::\nAlways here');

    expect(card.preview, 'Review the plan · Always here');
  });

  group('the preview', () {
    testWidgets('opens the blocks for now and folds the others until "Show all"', (tester) async {
      await _pumpPreview(tester, note, wednesday(9));

      expect(find.text('Always here.'), findsOneWidget);
      expect(find.text('Morning · active now'), findsOneWidget);
      expect(find.text('Review the plan'), findsOneWidget);
      // the evening and the weekend breakfast wait, folded
      expect(find.text('This block is active in the evening'), findsOneWidget);
      expect(find.text('This block is active at the weekend, in the morning'), findsOneWidget);
      expect(find.text('Write the journal'), findsNothing);
      expect(find.text('Long breakfast'), findsNothing);
      expect(find.textContaining(':::'), findsNothing);

      await tester.tap(find.text('Show all').first);
      await tester.pumpAndSettle();

      // all of them open, faded, and can be folded again
      expect(find.text('Write the journal'), findsOneWidget);
      expect(find.text('Long breakfast'), findsOneWidget);
      expect(
        tester
            .widget<Opacity>(find.ancestor(of: find.text('Write the journal'), matching: find.byType(Opacity)))
            .opacity,
        lessThan(1),
      );
      await tester.tap(find.text('Hide').first);
      await tester.pumpAndSettle();
      expect(find.text('Write the journal'), findsNothing);
    });

    testWidgets('at 1 a.m. the evening block is still open (dark theme)', (tester) async {
      await _pumpPreview(tester, note, wednesday(1), dark: true);

      expect(find.text('Evening · active now'), findsOneWidget);
      expect(find.text('Write the journal'), findsOneWidget);
      expect(find.text('This block is active in the morning'), findsOneWidget);
    });

    testWidgets('on a Saturday morning the combined block opens too', (tester) async {
      await _pumpPreview(tester, note, saturday(9));

      expect(find.text('Weekend · Morning · active now'), findsOneWidget);
      expect(find.text('Long breakfast'), findsOneWidget);
    });

    testWidgets('the view follows the clock while it is open', (tester) async {
      var now = wednesday(11, 59);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ContextMarkdown(data: note, now: () => now),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Review the plan'), findsOneWidget);

      now = wednesday(12);
      await tester.pump(const Duration(minutes: 1));

      expect(find.text('Review the plan'), findsNothing);
      expect(find.text('This block is active in the morning'), findsOneWidget);
    });
  });

  group('the editor', () {
    testWidgets('"Insert smart time block" asks for the time and wraps the selection', (tester) async {
      await pumpSignedInApp(
        tester,
        notes: FakeNotesRepository([testNote(id: 'n1', title: 'Day', content: 'stretch')]),
      );
      await openNoteCard(tester, 'Day');
      final content = find.byType(TextField).at(1);
      await tester.tap(content);
      await tester.pumpAndSettle();
      final controller = tester.widget<TextField>(content).controller!;
      controller.selection = const TextSelection(baseOffset: 0, extentOffset: 7);

      await tester.tap(find.byTooltip('Insert smart time block'));
      await tester.pumpAndSettle();
      expect(find.text('06:00–12:00'), findsOneWidget);
      expect(find.text('18:00–02:00'), findsOneWidget);
      await tester.tap(find.text('Evening'));
      await tester.pumpAndSettle();

      expect(controller.text, ':::context[evening]\nstretch\n:::');
    });

    testWidgets('preview shows one block for now and folds the other', (tester) async {
      // a weekday block and a weekend block: whatever today is, exactly one is open
      await pumpSignedInApp(
        tester,
        notes: FakeNotesRepository([
          testNote(
            id: 'n1',
            title: 'Week',
            content: 'Intro\n\n:::context[weekday]\nStand-up\n:::\n\n:::context[weekend]\nHike\n:::',
          ),
        ]),
      );
      await openNoteCard(tester, 'Week');

      await tester.tap(find.byTooltip('Preview'));
      await tester.pumpAndSettle();

      expect(find.text('Intro'), findsOneWidget);
      expect(find.textContaining('active now'), findsOneWidget);
      expect(find.textContaining('This block is active'), findsOneWidget);
      expect(find.text('Stand-up').evaluate().length + find.text('Hike').evaluate().length, 1);
      expect(find.textContaining(':::'), findsNothing);
    });
  });
}
