import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/cv_tailor/data/cv_exporter.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_tailoring.dart';
import 'package:qelvori/features/premium/data/premium_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  Finder button(String label) => find.widgetWithText(FilledButton, label);

  /// Signs in, tailors [sampleCv] and stays on the review step.
  Future<({FakeNotesRepository notes, FakeCvExporter exporter})> review(
    WidgetTester tester, {
    FakeCvExporter? exporter,
    FakeAiRepository? ai,
  }) async {
    reduceMotion(tester);
    final notes = FakeNotesRepository([testNote(id: 'cv', title: 'My CV', content: sampleCv)]);
    final cvExporter = exporter ?? FakeCvExporter();
    await pumpSignedInApp(tester, notes: notes, ai: ai, overrides: [cvExporterProvider.overrideWithValue(cvExporter)]);
    await goToTab(tester, 'Knowledge');
    await tester.tap(find.text('CV Tailor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('posting-text')), 'Backend Engineer: Java, Spring Boot.');
    await tester.tap(find.text('Choose the note with your CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My CV').last);
    await tester.pumpAndSettle();
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();
    return (notes: notes, exporter: cvExporter);
  }

  /// Accepts only the summary change, then "Build my CV".
  Future<void> acceptSummaryAndBuild(WidgetTester tester) async {
    final card = find.byKey(const ValueKey('e1'));
    await scrollTo(tester, card);
    await tapVisible(tester, find.descendant(of: card, matching: find.widgetWithText(OutlinedButton, 'Accept')));
    await tester.tap(button('Build my CV · 1 change'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String option) async {
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  testWidgets('"Build my CV" asks first: a note, a PDF or a PNG', (tester) async {
    final r = await review(tester);
    await acceptSummaryAndBuild(tester);

    expect(find.text('How should Vori prepare your CV?'), findsOneWidget);
    expect(find.text('Only the 1 change you accepted is used.'), findsOneWidget);
    expect(find.text('Save as a note'), findsOneWidget);
    expect(find.text('PDF document'), findsOneWidget);
    expect(find.text('PNG image'), findsOneWidget);
    expect(find.text('Made on your phone. It does not use an AI request.'), findsOneWidget);
    // nothing made yet
    expect(r.notes.lastCreate, isNull);
    expect(r.exporter.exports, isEmpty);
  });

  testWidgets('PDF: made from the accepted changes only, with the original sections in order', (tester) async {
    final r = await review(tester);
    await acceptSummaryAndBuild(tester);
    await choose(tester, 'PDF document');

    final export = r.exporter.exports.single;
    expect(export.format, CvExportFormat.pdf);
    expect(export.stem, 'Ceyda_Kahraman_CV_Backend_Engineer_Java');
    expect(export.title, 'CV · Backend Engineer (Java)');
    final md = export.markdown;
    // the accepted summary is in; the rejected or untouched suggestions are not
    expect(md, contains('Java backend developer who builds reliable REST API services.'));
    expect(md, contains('- Wrote services in Java for the payments team.'));
    expect(md, isNot(contains('Built Java REST API services')));
    expect(md, contains('Python, Docker, Java, Spring Boot'));
    expect(
      [md.indexOf('# Ceyda Kahraman'), md.indexOf('## Summary'), md.indexOf('## Experience'), md.indexOf('## Skills')],
      orderedEquals([
        0,
        ...[md.indexOf('## Summary'), md.indexOf('## Experience'), md.indexOf('## Skills')]..sort(),
      ]),
    );

    expect(find.text('Your CV is ready as a PDF.'), findsOneWidget);
    // no note is created and the review stays open to make another format
    expect(r.notes.lastCreate, isNull);
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);
  });

  testWidgets('PNG: one picture per page; two pages say so', (tester) async {
    final r = await review(tester, exporter: FakeCvExporter()..filesMade = 2);
    await acceptSummaryAndBuild(tester);
    await choose(tester, 'PNG image');

    expect(r.exporter.exports.single.format, CvExportFormat.png);
    expect(find.text('Your CV is ready as 2 images.'), findsOneWidget);
  });

  testWidgets('a single PNG page says "an image"', (tester) async {
    await review(tester);
    await acceptSummaryAndBuild(tester);
    await choose(tester, 'PNG image');
    expect(find.text('Your CV is ready as an image.'), findsOneWidget);
  });

  testWidgets('closing the sheet makes nothing', (tester) async {
    final r = await review(tester);
    await acceptSummaryAndBuild(tester);
    await tester.tapAt(const Offset(195, 60));
    await tester.pumpAndSettle();

    expect(find.text('How should Vori prepare your CV?'), findsNothing);
    expect(r.exporter.exports, isEmpty);
    expect(r.notes.lastCreate, isNull);
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);
  });

  testWidgets('an empty placeholder is pointed out before a PDF or PNG is made', (tester) async {
    final sample = sampleCvTailoring();
    final e1 = sample.edits[0];
    final ai = FakeAiRepository()
      ..cvAnswer = CvTailoring(
        role: sample.role,
        keywords: sample.keywords,
        matchScoreBefore: sample.matchScoreBefore,
        matchScoreAfter: sample.matchScoreAfter,
        missingKeywords: sample.missingKeywords,
        edits: [
          CvEdit(
            id: e1.id,
            section: e1.section,
            originalText: e1.originalText,
            suggestedText: 'Java backend developer who cut response times by [X%].',
            reason: e1.reason,
            start: e1.start,
            end: e1.end,
          ),
          sample.edits[1],
          sample.edits[2],
        ],
        originalCvMarkdown: sampleCv,
        tailoredFullMarkdown: '',
      );
    final r = await review(tester, ai: ai);
    await acceptSummaryAndBuild(tester);

    expect(find.text('Fill in the gaps first?'), findsOneWidget);
    expect(find.text('How should Vori prepare your CV?'), findsNothing);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(r.exporter.exports, isEmpty);

    await tester.tap(button('Build my CV · 1 change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Build anyway'));
    await tester.pumpAndSettle();
    await choose(tester, 'PDF document');
    expect(r.exporter.exports.single.markdown, contains('cut response times by [X%].'));
  });

  testWidgets('if the file cannot be made, Vori says so and the review stays', (tester) async {
    final r = await review(tester, exporter: FakeCvExporter()..failure = Exception('raster failed'));
    await acceptSummaryAndBuild(tester);
    await choose(tester, 'PNG image');

    expect(find.text('Vori could not make the image. Try the PDF, or save the CV as a note.'), findsOneWidget);
    expect(r.exporter.exports, hasLength(1));
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);

    r.exporter.failure = Exception('pdf failed');
    // the message goes away, then try the PDF
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(button('Build my CV · 1 change'));
    await tester.pumpAndSettle();
    await choose(tester, 'PDF document');
    expect(find.text('Vori could not make the PDF. Try again, or save the CV as a note.'), findsOneWidget);
  });

  testWidgets('with nothing accepted the sheet says the CV stays as it is', (tester) async {
    await review(tester);
    await tester.tap(button('Build my CV'));
    await tester.pumpAndSettle();
    expect(find.text('No changes accepted: your CV stays as it is.'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the format sheet follows the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      await review(tester);
      await acceptSummaryAndBuild(tester);

      for (final choice in ['note', 'pdf', 'png']) {
        final option = find.byKey(ValueKey('cv-build-$choice'));
        final card = tester.widget<Material>(find.ancestor(of: option, matching: find.byType(Material)).first);
        expect(card.color, colors.surface);
        expect((card.shape! as RoundedRectangleBorder).side.color, colors.border);
        final tile = tester.widget<Container>(find.descendant(of: option, matching: find.byType(Container)).first);
        expect((tile.decoration! as BoxDecoration).color, colors.primaryLight);
      }
      expect(tester.widget<Text>(find.text('PDF document')).style?.color, colors.textPrimary);
      expect(
        tester.widget<Text>(find.text('Made on your phone. It does not use an AI request.')).style?.color,
        colors.textSecondary,
      );
    });
  }

  testWidgets('Premium lists PDF export of notes; the CV export is free', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository(),
      overrides: [premiumRepositoryProvider.overrideWithValue(FakePremiumRepository())],
    );
    await goToTab(tester, 'Profile');
    await tester.tap(find.text('QELVORI Premium'));
    await tester.pumpAndSettle();
    expect(find.text('Export notes to PDF'), findsOneWidget);
    expect(find.text('Export to PDF'), findsNothing);
  });
}
