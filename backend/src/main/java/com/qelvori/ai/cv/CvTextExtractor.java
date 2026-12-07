package com.qelvori.ai.cv;

import com.qelvori.ai.exception.InvalidAiRequestException;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.text.PDFTextStripper;
import org.apache.pdfbox.text.TextPosition;
import org.apache.poi.xwpf.usermodel.IBodyElement;
import org.apache.poi.xwpf.usermodel.XWPFDocument;
import org.apache.poi.xwpf.usermodel.XWPFParagraph;
import org.apache.poi.xwpf.usermodel.XWPFTable;
import org.apache.poi.xwpf.usermodel.XWPFTableCell;
import org.apache.poi.xwpf.usermodel.XWPFTableRow;
import org.springframework.web.multipart.MultipartFile;

/**
 * Turns an uploaded CV (PDF, DOCX, Markdown or plain text) into clean Markdown: headings become
 * "## " lines, bullets become "- " items, and the lines a PDF breaks in the middle of a sentence are joined
 * again. Nothing is stored.
 */
final class CvTextExtractor {

    /** A bullet in a PDF: •, ▪, ●, ◦, -, *, – or ➢ at the start of a line. */
    private static final Pattern BULLET = Pattern.compile("^\\s*[•▪●◦‣∙·\\-*–➢►✓]\\s+");

    private CvTextExtractor() {
    }

    static String extract(MultipartFile file) {
        String name = file.getOriginalFilename() == null ? "" : file.getOriginalFilename().toLowerCase(Locale.ROOT);
        String type = file.getContentType() == null ? "" : file.getContentType().toLowerCase(Locale.ROOT);
        String text;
        try (InputStream in = file.getInputStream()) {
            if (name.endsWith(".pdf") || type.equals("application/pdf")) {
                text = pdf(in.readAllBytes());
            } else if (name.endsWith(".docx") || type.contains("wordprocessingml")) {
                text = docx(in);
            } else if (name.endsWith(".md") || name.endsWith(".markdown") || name.endsWith(".txt")
                    || type.startsWith("text/")) {
                text = new String(in.readAllBytes(), StandardCharsets.UTF_8);
            } else {
                throw new InvalidAiRequestException("Upload your CV as a PDF, DOCX or Markdown file.");
            }
        } catch (IOException | RuntimeException e) {
            if (e instanceof InvalidAiRequestException invalid) {
                throw invalid;
            }
            throw new InvalidAiRequestException("This file could not be read. Try another file or paste your CV.");
        }
        String markdown = tidy(text);
        if (markdown.isBlank()) {
            throw new InvalidAiRequestException(
                    "No text was found in this file (it may be a scanned picture). Paste your CV instead.");
        }
        return markdown;
    }

    static String pdf(byte[] bytes) throws IOException {
        try (PDDocument document = Loader.loadPDF(bytes)) {
            LineCollector collector = new LineCollector();
            collector.setSortByPosition(true);
            collector.getText(document);
            return pdfToMarkdown(collector.lines);
        }
    }

    /** One printed line of a PDF: where it starts and ends, how big its letters are, and its text. */
    record PdfLine(int page, float x, float right, float y, float size, float pageHeight, String text) {
    }

    /** Collects the PDF's lines with their place and letter size, instead of plain text. */
    private static final class LineCollector extends PDFTextStripper {

        private final List<PdfLine> lines = new ArrayList<>();
        private final StringBuilder text = new StringBuilder();
        private float x = -1;
        private float right;
        private float y;
        private float size;

        @Override
        protected void writeString(String chunk, List<TextPosition> positions) {
            if (positions.isEmpty()) {
                return;
            }
            TextPosition first = positions.getFirst();
            TextPosition last = positions.getLast();
            if (x < 0) {
                x = first.getXDirAdj();
                y = first.getYDirAdj();
            } else if (first.getXDirAdj() - right > first.getFontSizeInPt() * 3) {
                // a date or a place set far to the right of a title: "Developer · 2025 – Present"
                text.append(" · ");
            } else if (!text.isEmpty() && !Character.isWhitespace(text.charAt(text.length() - 1))) {
                text.append(' ');
            }
            text.append(chunk);
            right = last.getXDirAdj() + last.getWidthDirAdj();
            for (TextPosition position : positions) {
                size = Math.max(size, position.getFontSizeInPt());
            }
        }

        @Override
        protected void writeWordSeparator() {
            text.append(' ');
        }

        @Override
        protected void writeLineSeparator() {
            flush();
        }

        @Override
        protected void endPage(PDPage page) throws IOException {
            flush();
            super.endPage(page);
        }

        private void flush() {
            String line = text.toString().strip().replaceAll("\\s+", " ");
            if (!line.isEmpty()) {
                lines.add(new PdfLine(getCurrentPageNo(), x, right, y, size,
                        getCurrentPage().getMediaBox().getHeight(), line));
            }
            text.setLength(0);
            x = -1;
            size = 0;
        }
    }

    /** A line that opens with its own label, as skill lists do: "Databases & Cloud: PostgreSQL, ...". */
    private static final Pattern LABEL = Pattern.compile("^[\\p{L}][\\p{L}&/+.,() -]{1,30}:\\s");

    /** "Page 2 of 3", "2 / 3", "- 2 -": a page number on its own. */
    private static final Pattern PAGE_NUMBER = Pattern.compile(
            "(?i)^(page\\s*)?\\d+(\\s*(of|/)\\s*\\d+)?$|^-\\s*\\d+\\s*-$|.*\\bpage\\s+\\d+\\s+of\\s+\\d+$");

    /**
     * A PDF gives printed lines only, so the layout is read from where they sit and how big they are:
     * <ul>
     * <li>the first line (the name) becomes the title;</li>
     * <li>short lines in capitals (EXPERIENCE) or a known section name become "## " headings, and larger
     * lines under a section (a job or a project) "### ";</li>
     * <li>bullets become "- " items, whether the PDF wrote a bullet character or drew the bullet and only
     * indented its text;</li>
     * <li>a line that wraps a paragraph or a bullet is joined to it again;</li>
     * <li>the footer or header repeated on every page ("Name — CV, Page 1 of 2") is left out.</li>
     * </ul>
     */
    static String pdfToMarkdown(List<PdfLine> all) {
        List<PdfLine> lines = withoutPageFurniture(all);
        if (lines.isEmpty()) {
            return "";
        }
        float body = bodySize(lines);
        float margin = Float.MAX_VALUE;
        float columnRight = 0;
        for (PdfLine line : lines) {
            if (Math.abs(line.size() - body) < 0.6f) {
                margin = Math.min(margin, line.x());
                columnRight = Math.max(columnRight, line.right());
            }
        }
        // a wrapped line reaches (nearly) the right edge of the text
        float fullFrom = columnRight - (columnRight - margin) * 0.15f;

        List<String> out = new ArrayList<>();
        Block block = Block.NONE;
        PdfLine previous = null;
        boolean inSection = false;
        for (int i = 0; i < lines.size(); i++) {
            PdfLine line = lines.get(i);
            String text = line.text();
            boolean close = previous != null && previous.page() == line.page()
                    && line.y() - previous.y() <= Math.max(line.size(), previous.size()) * 1.6f;
            boolean wraps = previous != null && close && previous.right() >= fullFrom
                    && !previous.text().matches(".*[.!?:;]$") && !LABEL.matcher(text).find();

            if (i == 0) {
                if (line.size() >= body * 1.4f || (text.length() <= 60 && !text.contains("@") && !isHeading(text)
                        && !BULLET.matcher(text).find())) {
                    out.add("# " + text);
                    out.add("");
                    block = Block.NONE;
                    previous = line;
                    continue;
                }
            }
            if (isHeading(text) && line.size() >= body - 0.6f) {
                out.add("");
                out.add("## " + text);
                out.add("");
                inSection = true;
                block = Block.NONE;
            } else if (BULLET.matcher(text).find()) {
                out.add("- " + BULLET.matcher(text).replaceFirst(""));
                block = Block.TEXT_BULLET;
            } else if (block == Block.TEXT_BULLET && close && line.x() >= previous.x() - 2) {
                // the rest of a bullet that starts with a bullet character
                out.set(out.size() - 1, join(out.getLast(), text));
            } else if (inSection && line.size() > body + 0.6f && text.length() <= 120) {
                out.add("");
                out.add("### " + text);
                block = Block.NONE;
            } else if (line.x() > margin + 4 && line.size() <= body + 0.6f) {
                // an indented line: a bullet whose bullet is drawn, not written
                if (block == Block.DRAWN_BULLET && wraps && Math.abs(line.x() - previous.x()) < 2) {
                    out.set(out.size() - 1, join(out.getLast(), text));
                } else {
                    out.add("- " + text);
                    block = Block.DRAWN_BULLET;
                }
            } else if (block == Block.PARAGRAPH && wraps && Math.abs(line.size() - previous.size()) < 0.6f) {
                out.set(out.size() - 1, join(out.getLast(), text));
            } else {
                if (block == Block.PARAGRAPH) {
                    out.add("");
                }
                out.add(text);
                block = Block.PARAGRAPH;
            }
            previous = line;
        }
        return String.join("\n", out);
    }

    private enum Block { NONE, PARAGRAPH, TEXT_BULLET, DRAWN_BULLET }

    /** Joins a wrapped line; "real-" and "time" become "real-time". */
    private static String join(String start, String rest) {
        return start.endsWith("-") && start.length() > 1 && Character.isLetter(start.charAt(start.length() - 2))
                ? start + rest
                : start + " " + rest;
    }

    /** The size most of the text is set in. */
    private static float bodySize(List<PdfLine> lines) {
        Map<Float, Integer> chars = new HashMap<>();
        for (PdfLine line : lines) {
            chars.merge(Math.round(line.size() * 2) / 2f, line.text().length(), Integer::sum);
        }
        return chars.entrySet().stream().max(Map.Entry.comparingByValue()).orElseThrow().getKey();
    }

    /** Page numbers, and a header or footer that comes back on several pages, are not part of the CV. */
    private static List<PdfLine> withoutPageFurniture(List<PdfLine> lines) {
        Map<String, Set<Integer>> edgeLines = new HashMap<>();
        for (PdfLine line : lines) {
            if (nearEdge(line)) {
                edgeLines.computeIfAbsent(line.text().replaceAll("\\d+", "#"), k -> new HashSet<>()).add(line.page());
            }
        }
        List<PdfLine> kept = new ArrayList<>();
        for (PdfLine line : lines) {
            boolean repeated = nearEdge(line) && edgeLines.get(line.text().replaceAll("\\d+", "#")).size() > 1;
            boolean pageNumber = nearEdge(line) && PAGE_NUMBER.matcher(line.text()).matches();
            if (!repeated && !pageNumber) {
                kept.add(line);
            }
        }
        return kept;
    }

    private static boolean nearEdge(PdfLine line) {
        return line.y() > line.pageHeight() * 0.9f || line.y() < line.pageHeight() * 0.06f;
    }

    private static final List<String> SECTIONS = List.of("summary", "profile", "about me", "experience",
            "work experience", "professional experience", "employment", "education", "projects", "skills",
            "technical skills", "certifications", "languages", "awards", "publications", "volunteering",
            "interests", "references", "contact", "ozet", "deneyim", "is deneyimi", "egitim", "projeler",
            "yetenekler", "beceriler", "sertifikalar", "diller");

    private static boolean isHeading(String line) {
        if (line.length() > 40) {
            return false;
        }
        String folded = CvKeywords.fold(line).replaceAll("[:\\s]+$", "");
        if (SECTIONS.contains(folded)) {
            return true;
        }
        boolean hasLetter = line.chars().anyMatch(Character::isLetter);
        return hasLetter && line.length() >= 4 && line.equals(line.toUpperCase(Locale.ROOT))
                && line.chars().filter(Character::isLetter).count() >= 4 && !line.matches(".*\\d.*");
    }

    static String docx(InputStream in) throws IOException {
        try (XWPFDocument document = new XWPFDocument(in)) {
            List<String> out = new ArrayList<>();
            for (IBodyElement element : document.getBodyElements()) {
                if (element instanceof XWPFParagraph paragraph) {
                    out.add(paragraph(paragraph));
                } else if (element instanceof XWPFTable table) {
                    // CV templates often lay out with tables: each cell's paragraphs, in reading order
                    for (XWPFTableRow row : table.getRows()) {
                        for (XWPFTableCell cell : row.getTableCells()) {
                            for (XWPFParagraph paragraph : cell.getParagraphs()) {
                                out.add(paragraph(paragraph));
                            }
                        }
                    }
                }
            }
            return String.join("\n", out);
        }
    }

    private static String paragraph(XWPFParagraph paragraph) {
        String text = paragraph.getText().strip();
        if (text.isEmpty()) {
            return "";
        }
        String style = paragraph.getStyle() == null ? "" : paragraph.getStyle().toLowerCase(Locale.ROOT);
        if (style.startsWith("title")) {
            return "\n# " + text + "\n";
        }
        if (style.startsWith("heading")) {
            int level = style.replaceAll("\\D", "").isEmpty() ? 1 : Integer.parseInt(style.replaceAll("\\D", ""));
            return "\n" + "#".repeat(Math.min(level + 1, 4)) + " " + text + "\n";
        }
        // Word's list styles ("List Bullet", "List Paragraph") carry their bullets in the style
        if (paragraph.getNumID() != null || style.startsWith("list") || BULLET.matcher(text).find()) {
            return "- " + BULLET.matcher(text).replaceFirst("");
        }
        if (isHeading(text)) {
            return "\n## " + text + "\n";
        }
        return text + "\n";
    }

    /** No more than one empty line in a row, no trailing spaces. */
    static String tidy(String text) {
        return text.replace("\r\n", "\n").replaceAll("[ \\t]+\\n", "\n").replaceAll("\\n{3,}", "\n\n").strip();
    }
}
