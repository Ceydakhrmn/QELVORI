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

/// The fonts the PDF embeds: the app's Plus Jakarta Sans, which has every Turkish letter, with real italics
/// (a tech-stack line, a _word_) instead of upright letters.
class CvFonts {
  const CvFonts({
    required this.regular,
    required this.medium,
    required this.bold,
    required this.italic,
    required this.boldItalic,
  });

  final pw.Font regular;
  final pw.Font medium;
  final pw.Font bold;
  final pw.Font italic;
  final pw.Font boldItalic;

  static Future<CvFonts> load(AssetBundle bundle) async {
    Future<pw.Font> font(String weight) async =>
        pw.Font.ttf(await bundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    return CvFonts(
      regular: await font('Regular'),
      medium: await font('Medium'),
      bold: await font('Bold'),
      italic: await font('Italic'),
      boldItalic: await font('BoldItalic'),
    );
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

  /// Each page of [pdf] as a PNG picture on white paper, whatever the app's theme. A rendered page can come
  /// back with see-through pixels, which a gallery or chat in dark mode would show as black.
  Future<List<Uint8List>> rasterize(Uint8List pdf, {double dpi = pngDpi}) async => [
    await for (final page in Printing.raster(pdf, dpi: dpi))
      await PdfRaster(page.width, page.height, onWhitePaper(page.pixels)).toPng(),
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

/// The page is always white paper with dark ink, in light and dark theme alike: it is a document to send.
const cvPaper = PdfColors.white;
const _ink = PdfColor.fromInt(0xFF1F2328);
const _muted = PdfColor.fromInt(0xFF4B5058);
const _line = PdfColor.fromInt(0xFFC9CCD1);

/// Splits a line into words that keep their following spaces. The PDF package otherwise draws each word on
/// its own and leaves the spaces out of the text, so some ATS readers see "Builtwebservices" instead of words.
List<String> cvWords(String line) => [for (final m in _word.allMatches(line)) m[0]!];

final _word = RegExp(r'\S+\s*|\s+');

const _closing = ',.;:!?)]}%…’”»';
const _opening = '([{‘“«';

bool _space(String c) => c.trim().isEmpty;

/// Keeps punctuation on the same line as the word it belongs to. A line may break between two runs of
/// text, so in "**JavaScript**, HTML5" the comma could start the next line; here it joins the bold word
/// (as in print, punctuation takes the style of the word before it). An opening bracket joins the word after
/// it in the same way: "(**OpenAI**" stays together.
List<CvSpan> cvGlueSpans(List<CvSpan> spans) {
  CvSpan copy(CvSpan s, String text) => CvSpan(text, bold: s.bold, italic: s.italic);
  final out = [...spans];
  for (var i = 1; i < out.length; i++) {
    final prev = out[i - 1].text, cur = out[i].text;
    if (prev.isEmpty || cur.isEmpty || _space(prev[prev.length - 1])) {
      continue;
    }
    var n = 0;
    while (n < cur.length && _closing.contains(cur[n])) {
      n++;
    }
    if (n > 0) {
      out[i - 1] = copy(out[i - 1], prev + cur.substring(0, n));
      out[i] = copy(out[i], cur.substring(n));
    }
  }
  for (var i = out.length - 2; i >= 0; i--) {
    final cur = out[i].text, next = out[i + 1].text;
    if (cur.isEmpty || next.isEmpty || _space(next[0])) {
      continue;
    }
    var n = 0;
    while (n < cur.length && _opening.contains(cur[cur.length - 1 - n])) {
      n++;
    }
    if (n > 0) {
      out[i] = copy(out[i], cur.substring(0, cur.length - n));
      out[i + 1] = copy(out[i + 1], cur.substring(cur.length - n) + next);
    }
  }
  return [
    for (final s in out)
      if (s.text.isNotEmpty) s,
  ];
}

/// The longest block kept on one page with the heading above it; a longer one may start under the heading
/// and go on over the page.
const _keepLimit = 1500;

/// For each block, whether it must stay on the same page as the next one: a section heading and a job or
/// project title never end a page on their own, and neither does the short line right under a title (dates,
/// a tech stack); they move to the next page with the first lines below them.
List<bool> cvKeepWithNext(List<CvBlock> blocks) {
  int length(CvBlock b) => b.spans.fold(0, (n, s) => n + s.text.length);
  return [
    for (var i = 0; i < blocks.length; i++)
      i + 1 < blocks.length &&
          length(blocks[i + 1]) <= _keepLimit &&
          switch (blocks[i].kind) {
            CvBlockKind.heading || CvBlockKind.subheading => true,
            CvBlockKind.paragraph => i > 0 && blocks[i - 1].kind == CvBlockKind.subheading && length(blocks[i]) <= 300,
            _ => false,
          },
  ];
}

/// Lays RGBA [pixels] over white paper: every pixel comes out fully opaque, see-through parts turn white.
Uint8List onWhitePaper(Uint8List pixels) {
  final out = Uint8List(pixels.length);
  for (var i = 0; i + 3 < pixels.length; i += 4) {
    final alpha = pixels[i + 3];
    final paper = 255 - alpha;
    for (var c = 0; c < 3; c++) {
      out[i + c] = (pixels[i + c] * alpha + 255 * paper + 127) ~/ 255;
    }
    out[i + 3] = 255;
  }
  return out;
}

/// The page margins: 2 cm at the sides, 1.8 cm at the top and bottom, as on a printed CV.
const cvMargin = pw.EdgeInsets.symmetric(horizontal: 2 * PdfPageFormat.cm, vertical: 1.8 * PdfPageFormat.cm);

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
    font: switch ((s.bold, s.italic)) {
      (true, true) => fonts.boldItalic,
      (false, true) => fonts.italic,
      (true, false) => fonts.bold,
      (false, false) => base ?? fonts.regular,
    },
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
        for (final s in cvGlueSpans(b.spans))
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

  // a heading or a title and the lines it must stay with become one piece, which a page break cannot split
  final keep = cvKeepWithNext(blocks);
  final pieces = <pw.Widget>[];
  for (var i = 0; i < widgets.length; i++) {
    final group = [widgets[i]];
    while (i < keep.length && keep[i] && i + 1 < widgets.length) {
      group.add(widgets[++i]);
    }
    pieces.add(
      group.length == 1
          ? group.single
          // a plain Column may be split over two pages; an Inseparable one moves to the next page as one piece
          : pw.Inseparable(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: group),
            ),
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: cvMargin,
        theme: pw.ThemeData.withFont(
          base: fonts.regular,
          bold: fonts.bold,
          italic: fonts.italic,
          boldItalic: fonts.boldItalic,
        ),
        // a painted white page, so the PDF and the PNG made from it never show a dark viewer through
        buildBackground: (context) => pw.FullPage(ignoreMargins: true, child: pw.Container(color: cvPaper)),
      ),
      maxPages: 40,
      build: (context) => pieces,
    ),
  );
  return doc.save();
}
