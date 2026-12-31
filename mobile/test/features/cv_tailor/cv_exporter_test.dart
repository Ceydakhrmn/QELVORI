import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qelvori/features/cv_tailor/data/cv_exporter.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_document.dart';

/// PNG pages without the raster engine, which only runs on a device or in a browser.
class _TwoPageRaster extends CvExporter {
  @override
  Future<List<Uint8List>> rasterize(Uint8List pdf, {double dpi = CvExporter.pngDpi}) async => [
    Uint8List.fromList([1]),
    Uint8List.fromList([2]),
  ];
}

const _turkish = 'çğıİöşüÇĞÖŞÜ';

int _pages(Uint8List pdf) => RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(pdf)).length;

/// The drawing commands of every page, unpacked.
String _drawing(Uint8List pdf) {
  final raw = latin1.decode(pdf);
  final out = StringBuffer();
  for (final m in RegExp(r'(?<!end)stream\r?\n').allMatches(raw)) {
    final end = raw.indexOf('endstream', m.end);
    if (end < 0) {
      continue;
    }
    try {
      out.writeln(latin1.decode(zlib.decode(pdf.sublist(m.end, end))));
    } on FormatException {
      // a font or another stream that is not deflated drawing
    }
  }
  return out.toString();
}

const _whitePage = '0 0 595.27559 841.88976 re 1 1 1 rg f';

/// The drawing commands of each page, in order (each page starts by painting itself white).
List<String> _pageDrawings(Uint8List pdf) => [for (final d in _drawing(pdf).split(_whitePage).skip(1)) d];

/// The size of the last text drawn on a page: 12.5 is a section heading, 11 a job or project title.
double? _lastTextSize(String page) {
  final sizes = RegExp(r'/F\d+ ([\d.]+) Tf').allMatches(page).toList();
  return sizes.isEmpty ? null : double.parse(sizes.last[1]!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const cv = '''# Şule Öztürk
sule@example.com · İzmir

## Özet
Güvenilir web servisleri geliştiren backend geliştirici; **Java** ve _Spring Boot_.

## Deneyim
- Ödeme ekibi için REST API servisleri yazdım.
- Iğdır ve Çanakkale ofislerine destek verdim.
''';

  test('the embedded Plus Jakarta Sans has every Turkish letter, in every weight', () async {
    final fonts = await CvFonts.load(rootBundle);
    for (final font in [fonts.regular, fonts.medium, fonts.bold]) {
      final glyphs = TtfParser((font as pw.TtfFont).data).charToGlyphIndexMap;
      for (final rune in '$_turkish•–·’'.runes) {
        expect(glyphs.containsKey(rune), isTrue, reason: 'missing ${String.fromCharCode(rune)}');
      }
    }
  });

  test('a Turkish CV becomes a one-page A4 PDF with the font embedded', () async {
    final pdf = await CvExporter().buildPdf(cv, title: 'CV · Backend');
    final raw = latin1.decode(pdf);
    expect(raw.startsWith('%PDF-'), isTrue);
    expect(_pages(pdf), 1);
    // A4 in points
    expect(raw, contains('/MediaBox[0 0 595.27559 841.88976]'));
    // the font travels inside the file, so the letters look the same everywhere
    expect(raw, contains('/FontFile2'));
    expect(raw, contains('PlusJakartaSans'));
  });

  test('the page is painted white with dark ink, so a dark viewer never shows through', () async {
    final drawing = _drawing(await CvExporter().buildPdf(cv));
    // the whole A4 page is filled white before any text is drawn
    expect(drawing, contains(_whitePage));
    expect(drawing.indexOf(_whitePage), lessThan(drawing.indexOf('BT')));
    // the text is near-black ink (#1F2328), never white
    expect(drawing, contains('0.12157 0.13725 0.15686 rg'));
    expect(RegExp(r'\b1 1 1 rg BT').hasMatch(drawing), isFalse);
  });

  test('every page of a long CV is white paper', () async {
    final long = StringBuffer('# Ceyda Kahraman\n\n## Experience\n');
    for (var i = 0; i < 120; i++) {
      long.writeln('- Built and shipped feature number $i for the payments team, with tests.');
    }
    final pdf = await CvExporter().buildPdf(long.toString());
    expect(_whitePage.allMatches(_drawing(pdf)).length, _pages(pdf));
  });

  test('margins are 2 cm at the sides and 1.8 cm at the top and bottom, as on a printed CV', () async {
    expect(cvMargin.left, closeTo(56.69, 0.01));
    expect(cvMargin.right, cvMargin.left);
    expect(cvMargin.top, closeTo(51.02, 0.01));
    expect(cvMargin.bottom, cvMargin.top);
    // the name starts 2 cm from the left edge
    expect(_drawing(await CvExporter().buildPdf(cv)), contains('1 0 0 1 56.69291 '));
  });

  test('PNG pixels are laid on white paper: see-through turns white, ink stays dark', () {
    final pixels = Uint8List.fromList([
      0, 0, 0, 0, // fully see-through (shown black in a dark gallery before)
      31, 35, 40, 255, // ink
      0, 0, 0, 128, // half see-through black, the soft edge of a letter
      255, 255, 255, 255, // paper
    ]);
    expect(onWhitePaper(pixels), [255, 255, 255, 255, 31, 35, 40, 255, 127, 127, 127, 255, 255, 255, 255, 255]);
    expect(onWhitePaper(Uint8List(0)), isEmpty);
  });

  test('punctuation stays on the line of the bold word before it', () {
    expect(cvGlueSpans(const [CvSpan('JavaScript', bold: true), CvSpan(', HTML5 and CSS3.')]), const [
      CvSpan('JavaScript,', bold: true),
      CvSpan(' HTML5 and CSS3.'),
    ]);
    // an opening bracket joins the word after it, a closing one the word before it
    final spans = cvGlueSpans(const [
      CvSpan('AI APIs ('),
      CvSpan('OpenAI', bold: true),
      CvSpan(', '),
      CvSpan('Groq', bold: true),
      CvSpan(') for sync.'),
    ]);
    expect(spans, const [
      CvSpan('AI APIs '),
      CvSpan('(OpenAI,', bold: true),
      CvSpan(' '),
      CvSpan('Groq)', bold: true),
      CvSpan(' for sync.'),
    ]);
    // after a space nothing moves, and no letter is lost or added
    const spaced = [CvSpan('Java ', bold: true), CvSpan(', SQL')];
    expect(cvGlueSpans(spaced), spaced);
    expect(cvGlueSpans(const [CvSpan('a'), CvSpan('.', italic: true)]), const [CvSpan('a.')]);
    expect(cvGlueSpans(const []), isEmpty);
  });

  test('headings and titles stay with the lines below them', () {
    final blocks = parseCvMarkdown('''# Ceyda Kahraman
## Key Projects
### QELVORI · Cross-Platform
_Flutter, Java (Spring Boot), PostgreSQL_
- Built a Markdown notes app.
- Added an AI assistant.
## Education''');
    expect(cvKeepWithNext(blocks), [false, true, true, true, false, false, false]);
    // a very long block may start under its heading and go on over the page
    final long = parseCvMarkdown('## Summary\n${'word ' * 400}');
    expect(cvKeepWithNext(long), [false, false]);
  });

  test('no page ends with a section heading or a project title on its own', () async {
    for (var filler = 30; filler < 62; filler++) {
      final md = StringBuffer('# Ceyda Kahraman\n\n## Experience\n');
      for (var i = 0; i < filler; i++) {
        md.writeln('- Shipped feature $i for the payments team.');
      }
      md
        ..writeln('## Key Projects')
        ..writeln('### QELVORI · Cross-Platform')
        ..writeln('_Flutter, Java (Spring Boot), PostgreSQL_')
        ..writeln('- Built a Markdown notes app with an AI assistant.')
        ..writeln('- Wrote the Spring Boot backend.');
      final pages = _pageDrawings(await CvExporter().buildPdf(md.toString()));
      for (final page in pages.take(pages.length - 1)) {
        expect(_lastTextSize(page), isNot(anyOf(12.5, 11.0)), reason: 'with $filler bullets a page ends on a title');
      }
    }
  });

  test('italic text uses the real Plus Jakarta Sans italic, which has every Turkish letter', () async {
    for (final weight in ['Italic', 'BoldItalic']) {
      final data = await rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf');
      final glyphs = TtfParser(data).charToGlyphIndexMap;
      for (final rune in _turkish.runes) {
        expect(glyphs.containsKey(rune), isTrue, reason: '$weight is missing ${String.fromCharCode(rune)}');
      }
    }
    final italic = latin1.decode(await CvExporter().buildPdf('# Şule\n_Flutter, Dart, ılık çiğ_\n'));
    expect(italic, contains('PlusJakartaSansItalic'));
    // a CV without italics does not carry the italic font
    expect(
      latin1.decode(await CvExporter().buildPdf(cv.replaceAll('_', ''))),
      isNot(contains('PlusJakartaSansItalic')),
    );
  });

  test('words keep their spaces, so ATS readers see words and not one long run', () {
    expect(cvWords('Built Java  REST services'), ['Built ', 'Java  ', 'REST ', 'services']);
    expect(cvWords(' çalışkan, ılımlı '), [' ', 'çalışkan, ', 'ılımlı ']);
    expect(cvWords(''), isEmpty);
    const line = 'Ödeme ekibi için Java ile servisler yazdım. ';
    expect(cvWords(line).join(), line);
  });

  test('a long CV flows onto more pages', () async {
    final long = StringBuffer('# Ceyda Kahraman\n\n## Experience\n');
    for (var i = 0; i < 120; i++) {
      long.writeln('- Built and shipped feature number $i for the payments team, with tests.');
    }
    final pdf = await CvExporter().buildPdf(long.toString());
    expect(_pages(pdf), greaterThan(1));
  });

  test('an empty CV still gives a valid page', () async {
    final pdf = await CvExporter().buildPdf('');
    expect(_pages(pdf), 1);
  });

  test('PDF is one file; PNG is one picture per page, numbered', () async {
    final exporter = _TwoPageRaster();
    final pdf = await exporter.files(cv, CvExportFormat.pdf, stem: 'Şule_Öztürk_CV');
    expect(pdf.single.name, 'Şule_Öztürk_CV.pdf');
    expect(pdf.single.mimeType, 'application/pdf');

    final png = await exporter.files(cv, CvExportFormat.png, stem: 'Şule_Öztürk_CV');
    expect(png.map((f) => f.name), ['Şule_Öztürk_CV_page_1.png', 'Şule_Öztürk_CV_page_2.png']);
    expect(png.every((f) => f.mimeType == 'image/png'), isTrue);
  });

  test('PNG pages are 200 dpi: an A4 page is 1653 × 2338 pixels', () {
    expect((595.27559 / 72 * CvExporter.pngDpi).floor(), 1653);
    expect((841.88976 / 72 * CvExporter.pngDpi).floor(), 2338);
  });
}
