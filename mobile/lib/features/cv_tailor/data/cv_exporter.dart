import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/cv_document.dart';

/// The CV as a file to send: a PDF document or one PNG picture per page.
enum CvExportFormat { pdf, png }

/// A file ready to share.
class CvFile {
  const CvFile(this.name, this.bytes, this.mimeType);

  final String name;
  final Uint8List bytes;
  final String mimeType;
}

/// The fonts the PDF embeds: the app's Plus Jakarta Sans, which has every Turkish letter.
class CvFonts {
  const CvFonts({required this.regular, required this.medium, required this.bold});

  final pw.Font regular;
  final pw.Font medium;
  final pw.Font bold;

  static Future<CvFonts> load(AssetBundle bundle) async {
    Future<pw.Font> font(String weight) async =>
        pw.Font.ttf(await bundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    return CvFonts(regular: await font('Regular'), medium: await font('Medium'), bold: await font('Bold'));
  }
}

/// Builds the CV on the device (no server, no AI use) and hands it to the share sheet.
class CvExporter {
  CvExporter({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  CvFonts? _fonts;

  /// The PNG pictures are 200 dpi: an A4 page is 1654 × 2339 pixels.
  static const double pngDpi = 200;

  Future<CvFonts> _loadFonts() async => _fonts ??= await CvFonts.load(_bundle);

  /// A one-column A4 PDF with real, selectable text: no tables, columns or pictures, so an ATS reads it
  /// in the same order as a person.
  Future<Uint8List> buildPdf(String markdown, {String? title}) async =>
      buildCvPdf(parseCvMarkdown(markdown), await _loadFonts(), title: title);

  /// Each page of [pdf] as a PNG picture.
  Future<List<Uint8List>> rasterize(Uint8List pdf, {double dpi = pngDpi}) async => [
    await for (final page in Printing.raster(pdf, dpi: dpi)) await page.toPng(),
  ];

  /// The files for [format]: one PDF, or one PNG per page named `…_page_1.png`, `…_page_2.png`.
  Future<List<CvFile>> files(String markdown, CvExportFormat format, {required String stem, String? title}) async {
    final pdf = await buildPdf(markdown, title: title);
    if (format == CvExportFormat.pdf) {
      return [CvFile('$stem.pdf', pdf, 'application/pdf')];
    }
    final pages = await rasterize(pdf);
    return [
      for (var i = 0; i < pages.length; i++)
        CvFile(pages.length == 1 ? '$stem.png' : '${stem}_page_${i + 1}.png', pages[i], 'image/png'),
    ];
  }

  /// Opens the share sheet with [files]; on the web, where files cannot be shared, they download.
  Future<void> share(List<CvFile> files, {required String subject}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [for (final f in files) XFile.fromData(f.bytes, name: f.name, mimeType: f.mimeType)],
        fileNameOverrides: [for (final f in files) f.name],
        subject: subject,
        title: subject,
      ),
    );
  }

  /// Builds the files for [format] and shares them. Returns how many files were made.
  Future<int> export(String markdown, CvExportFormat format, {required String stem, String? title}) async {
    final made = await files(markdown, format, stem: stem, title: title);
    await share(made, subject: title ?? stem.replaceAll('_', ' '));
    return made.length;
  }
}

final cvExporterProvider = Provider<CvExporter>((ref) => CvExporter());

const _ink = PdfColor.fromInt(0xFF1F2328);
const _muted = PdfColor.fromInt(0xFF4B5058);
const _line = PdfColor.fromInt(0xFFC9CCD1);

/// Splits a line into words that keep their following spaces. The PDF package otherwise draws each word on
/// its own and leaves the spaces out of the text, so some ATS readers see "Builtwebservices" instead of words.
List<String> cvWords(String line) => [for (final m in _word.allMatches(line)) m[0]!];

final _word = RegExp(r'\S+\s*|\s+');

/// The page itself, separate from the fonts and the bundle so tests can build it directly.
Future<Uint8List> buildCvPdf(List<CvBlock> blocks, CvFonts fonts, {String? title}) {
  final name = cvName(blocks);
  final doc = pw.Document(
    title: title ?? (name == null ? 'CV' : '$name · CV'),
    author: name,
    creator: 'QELVORI',
    subject: 'Curriculum vitae',
    keywords: 'CV, resume',
  );
  pw.TextStyle style(CvSpan s, double size, {pw.Font? base, PdfColor color = _ink}) => pw.TextStyle(
    font: s.bold ? fonts.bold : (base ?? fonts.regular),
    fontSize: size,
    color: color,
    fontStyle: s.italic ? pw.FontStyle.italic : pw.FontStyle.normal,
    lineSpacing: 2.2,
    // the spaces are real characters (see [cvWords]), so no extra gap is added between words
    wordSpacing: 0,
  );
  pw.Widget rich(CvBlock b, double size, {pw.Font? base, PdfColor color = _ink}) => pw.RichText(
    lineSplitter: cvWords,
    text: pw.TextSpan(
      children: [
        for (final s in b.spans)
          pw.TextSpan(
            text: s.text,
            style: style(s, size, base: base, color: color),
          ),
      ],
    ),
  );

  final widgets = <pw.Widget>[];
  for (var i = 0; i < blocks.length; i++) {
    final b = blocks[i];
    final next = i + 1 < blocks.length ? blocks[i + 1] : null;
    switch (b.kind) {
      case CvBlockKind.name:
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: rich(b, 22, base: fonts.bold),
          ),
        );
      case CvBlockKind.heading:
        widgets.add(
          pw.Container(
            margin: pw.EdgeInsets.only(top: widgets.isEmpty ? 0 : 14, bottom: 6),
            padding: const pw.EdgeInsets.only(bottom: 3),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.8)),
            ),
            child: rich(b, 12.5, base: fonts.bold),
          ),
        );
      case CvBlockKind.subheading:
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6, bottom: 2),
            child: rich(b, 11, base: fonts.medium),
          ),
        );
      case CvBlockKind.bullet:
        widgets.add(
          pw.Padding(
            padding: pw.EdgeInsets.only(left: 4 + b.level * 14.0, bottom: 2.5),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: b.marker == null ? 10 : 16,
                  child: pw.Text(
                    b.marker ?? '•',
                    style: pw.TextStyle(font: fonts.regular, fontSize: 10.5, color: _ink),
                  ),
                ),
                pw.Expanded(child: rich(b, 10.5)),
              ],
            ),
          ),
        );
      case CvBlockKind.paragraph:
        // the lines right under the name (contact details) are a little lighter
        final underName = widgets.isNotEmpty && blocks.take(i).every((x) => x.kind != CvBlockKind.heading);
        widgets.add(
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: next?.kind == CvBlockKind.paragraph ? 2 : 4),
            child: rich(b, 10.5, color: underName ? _muted : _ink),
          ),
        );
      case CvBlockKind.rule:
        widgets.add(pw.Divider(color: _line, thickness: 0.8, height: 12));
    }
  }
  if (widgets.isEmpty) {
    widgets.add(pw.Text(' ', style: pw.TextStyle(font: fonts.regular)));
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.symmetric(horizontal: 50, vertical: 46),
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
        italic: fonts.regular,
        boldItalic: fonts.bold,
      ),
      maxPages: 40,
      build: (context) => widgets,
    ),
  );
  return doc.save();
}
