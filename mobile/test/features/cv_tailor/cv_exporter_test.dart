import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qelvori/features/cv_tailor/data/cv_exporter.dart';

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
