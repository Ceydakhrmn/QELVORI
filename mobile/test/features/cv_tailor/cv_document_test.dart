import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_document.dart';

void main() {
  const cv = '''# Ceyda Kahraman
ceyda@example.com · İstanbul

## Summary

Backend developer who builds **reliable** web services.

## Experience

### Intern · 2024 – 2025
- Built Java REST API services, [X% faster] responses.
- Wrote _integration_ tests
  - Nested detail
1. First numbered point

## Skills
Java, Spring Boot, PostgreSQL
''';

  test('every line comes out once, in the same order, with the marks taken off', () {
    final blocks = parseCvMarkdown(cv);
    expect(blocks.map((b) => '${b.kind.name}: ${b.text}').toList(), [
      'name: Ceyda Kahraman',
      'paragraph: ceyda@example.com · İstanbul',
      'heading: Summary',
      'paragraph: Backend developer who builds reliable web services.',
      'heading: Experience',
      'subheading: Intern · 2024 – 2025',
      'bullet: Built Java REST API services, [X% faster] responses.',
      'bullet: Wrote integration tests',
      'bullet: Nested detail',
      'bullet: First numbered point',
      'heading: Skills',
      'paragraph: Java, Spring Boot, PostgreSQL',
    ]);
  });

  test('section headings keep their own words and order', () {
    final headings = [
      for (final b in parseCvMarkdown(cv))
        if (b.kind == CvBlockKind.heading) b.text,
    ];
    expect(headings, ['Summary', 'Experience', 'Skills']);
  });

  test('bullets keep their level and numbers', () {
    final bullets = parseCvMarkdown(cv).where((b) => b.kind == CvBlockKind.bullet).toList();
    expect(bullets.map((b) => b.level), [0, 0, 1, 0]);
    expect(bullets.map((b) => b.marker), [null, null, null, '1.']);
  });

  test('bold and italic become styled runs', () {
    final summary = parseCvMarkdown(cv)[3];
    expect(summary.spans, const [
      CvSpan('Backend developer who builds '),
      CvSpan('reliable', bold: true),
      CvSpan(' web services.'),
    ]);
    expect(parseInline('Wrote _integration_ tests'), const [
      CvSpan('Wrote '),
      CvSpan('integration', italic: true),
      CvSpan(' tests'),
    ]);
  });

  test('marks that are part of the text stay as text', () {
    expect(parseInline('snake_case_name and C* or 5 * 3').map((s) => s.text).join(), 'snake_case_name and C* or 5 * 3');
    expect(parseInline(r'Price \*not\* bold').single, const CvSpan('Price *not* bold'));
    expect(parseInline('an open **mark').map((s) => s.text).join(), 'an open **mark');
  });

  test('links show their text, placeholders and Turkish letters stay', () {
    expect(
      parseInline('[GitHub](https://github.com/ceyda) · <mailto:a@b.com>').map((s) => s.text).join(),
      'GitHub · a@b.com',
    );
    expect(parseInline('Reduced cost by [X%]').single.text, 'Reduced cost by [X%]');
    expect(parseInline('Çalışkan, güçlü, ılımlı; İŞÖĞÜ').single.text, 'Çalışkan, güçlü, ılımlı; İŞÖĞÜ');
  });

  test('a later # heading is a section, rules and table rows are read too', () {
    final blocks = parseCvMarkdown('# Name\n# Projects\n---\n| Tool | Years |\n|---|---|\n| Java | 3 |\n> A quote');
    expect(blocks.map((b) => '${b.kind.name}: ${b.text}').toList(), [
      'name: Name',
      'heading: Projects',
      'rule: ',
      'paragraph: Tool · Years',
      'paragraph: Java · 3',
      'paragraph: A quote',
    ]);
  });

  test('a CV without a # heading has no name and keeps every line', () {
    final blocks = parseCvMarkdown('Summary: Junior developer.\nSkills: Java, Spring, SQL');
    expect(cvName(blocks), isNull);
    expect(blocks.map((b) => b.text), ['Summary: Junior developer.', 'Skills: Java, Spring, SQL']);
    expect(parseCvMarkdown('   \n\n'), isEmpty);
  });

  test('file names are safe and keep Turkish letters', () {
    expect(
      cvFileStem(name: 'Ceyda Kahraman', role: 'Backend Engineer (Java)'),
      'Ceyda_Kahraman_CV_Backend_Engineer_Java',
    );
    expect(cvFileStem(name: 'Şule Öztürk', role: 'Yazılım / Geliştirici'), 'Şule_Öztürk_CV_Yazılım_Geliştirici');
    expect(cvFileStem(), 'CV');
    expect(cvFileStem(role: 'x' * 200).length, 80);
  });
}
